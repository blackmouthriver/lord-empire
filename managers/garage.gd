extends Node
## Gestor del taxi del jugador: alquiler en la agencia y renta (HU-18), desgaste por viaje,
## averías y reparación (HU-07).
##
## Flujo: escena -> rent()/repair() -> CarCatalog/WearRules (core) -> GameState -> EventBus.
## Al aceptar un pedido tira el dado de avería; si sale, el taxi falla al recoger al pasajero
## (a mitad de carrera) y el viaje se pierde.

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _breakdown_pending: bool = false
var _catalog: CarCatalog = null
var _own_spec: CarSpec = null


func _ready() -> void:
	_rng.randomize()
	var cars: Array = []
	var stored: Variant = Config.get_section("rental").get("cars")
	if stored is Array:
		cars = stored
	_catalog = CarCatalog.from_list(cars)
	var own: Dictionary = Config.get_section("own_taxi").get("car", {})
	_own_spec = CarSpec.from_dict(own)
	EventBus.sim_ticked.connect(_charge_rent)
	EventBus.order_accepted.connect(_on_order_accepted)
	EventBus.trip_picked_up.connect(_on_trip_picked_up)
	EventBus.trip_completed.connect(_on_trip_completed)
	start()


## Partida nueva: todavía sin taxi (se alquila en la agencia) y sin desgaste.
func start() -> void:
	_breakdown_pending = false
	GameState.car_id = ""
	GameState.car_owned = false
	GameState.rent_debt = 0.0
	GameState.broken = false
	GameState.taxi_upgrades = {}
	_set_wear(0.0)


## Carga el taxi de una partida guardada (lo usa SaveGame). Un modelo que ya no existe pasa al
## más barato de la agencia.
func restore(
	car_id: String,
	owned: bool,
	rent_debt: float,
	wear: float,
	broken: bool,
	upgrades: Dictionary = {}
) -> void:
	_breakdown_pending = false
	var tree: UpgradeTree = Workshop.tree()
	GameState.taxi_upgrades = upgrades.duplicate() if tree.is_valid_levels(upgrades) else {}
	GameState.car_owned = owned and car_id == _own_spec.id
	var known: bool = GameState.car_owned or _catalog.find(car_id) != null
	GameState.car_id = car_id if known else ""
	GameState.rent_debt = maxf(rent_debt, 0.0)
	GameState.broken = broken
	_set_wear(wear)


## La agencia de alquiler.
func catalog() -> CarCatalog:
	return _catalog


## true si el jugador ya tiene taxi (alquilado o propio).
func has_car() -> bool:
	return not GameState.car_id.is_empty()


## Datos del taxi actual. Sin taxi todavía, los del más barato (solo para dibujar).
func current_spec() -> CarSpec:
	if GameState.car_owned:
		return Workshop.tree().apply(_own_spec, GameState.taxi_upgrades)
	var spec: CarSpec = _catalog.find(GameState.car_id)
	return spec if spec != null else _catalog.cheapest()


## Si se puede alquilar car_id ahora.
func check_rent(car_id: String) -> CarCatalog.RentCheck:
	return _catalog.check_rent(
		car_id, GameState.car_id, GameState.money.to_float(), GameState.rent_debt
	)


## Precio del taxi propio (HU-19).
func own_taxi_cost() -> BigNumber:
	return BigNumber.from_float(Config.get_float("own_taxi", "cost"))


## true si se puede comprar el taxi propio: se está alquilando, sin deuda de renta, sin viaje
## en curso y con el dinero.
func can_buy_own_taxi() -> bool:
	return (
		has_car()
		and not GameState.car_owned
		and GameState.rent_debt <= 0.0
		and not Trips.has_active_trip()
		and GameState.money.is_greater_or_equal(own_taxi_cost())
	)


## Por qué no se puede comprar el taxi propio ahora (clave de texto), o "" si se puede. Así el
## botón desactivado dice qué falta en vez de no hacer nada.
func own_taxi_block_key() -> String:
	if not has_car() or GameState.car_owned:
		return "CAR_BUY_BLOCK_NO_RENTAL"
	if GameState.rent_debt > 0.0:
		return "CAR_BUY_BLOCK_DEBT"
	if Trips.has_active_trip():
		return "CAR_BUY_BLOCK_TRIP"
	if not GameState.money.is_greater_or_equal(own_taxi_cost()):
		return "CAR_BUY_BLOCK_MONEY"
	return ""


## Comando: comprar el taxi propio y devolver el alquilado. Se deja de pagar renta; el taxi
## llega nuevo y con el tanque lleno. false si no se puede.
func buy_own_taxi() -> bool:
	if not can_buy_own_taxi() or not GameState.try_spend(own_taxi_cost()):
		return false
	GameState.car_owned = true
	GameState.car_id = _own_spec.id
	_new_car()
	EventBus.own_taxi_bought.emit()
	return true


## El taxi propio sin mejoras (para mostrar cuánto cambió).
func own_base_spec() -> CarSpec:
	return _own_spec


## Comando: alquilar car_id pagando la entrada. El taxi llega nuevo y con el tanque lleno.
## false si no se puede.
func rent(car_id: String) -> bool:
	if GameState.car_owned or Trips.has_active_trip():
		return false
	if check_rent(car_id) != CarCatalog.RentCheck.OK:
		return false
	if not GameState.try_spend(BigNumber.from_float(_catalog.find(car_id).entry_fee)):
		return false
	GameState.car_id = car_id
	GameState.car_owned = false
	_new_car()
	EventBus.car_rented.emit(car_id)
	return true


## Un taxi recién llegado: sin desgaste ni avería y con el tanque lleno.
func _new_car() -> void:
	_breakdown_pending = false
	GameState.broken = false
	_set_wear(0.0)
	Economy.fill_tank()


## Cambia el azar de las averías (las pruebas pasan uno con semilla).
func set_rng(rng: RandomNumberGenerator) -> void:
	_rng = rng


## true si el desgaste pasó el umbral: puede fallar a mitad de carrera.
func is_risky() -> bool:
	return WearRules.is_risky(GameState.wear, _threshold())


## Lo que cuesta reparar ahora.
func repair_cost() -> BigNumber:
	# El taller de la vivienda (HU-21), el taller mecánico propio (HU-39) y el primo Toño
	# (HU-41, solo sin taller propio) abaratan las reparaciones.
	var full_cost: float = (
		Config.get_float("wear", "repair_cost")
		* (1.0 - Housing.repair_discount())
		* (1.0 - Shops.effect("repair"))
		* (1.0 - Family.repair_discount())
	)
	return WearRules.repair_cost(GameState.wear, full_cost)


## true si hay algo que reparar y alcanza el dinero.
func can_repair() -> bool:
	var cost: BigNumber = repair_cost()
	return not cost.is_zero() and GameState.money.is_greater_or_equal(cost)


## true si el taxi está averiado y no alcanza para repararlo: se ofrece la reparación de
## emergencia gratis para no quedar atrapado.
func needs_emergency_repair() -> bool:
	return GameState.broken and not can_repair()


## Comando: reparar pagando. Deja el desgaste en 0. false si no se puede.
func repair() -> bool:
	if not can_repair() or not GameState.try_spend(repair_cost()):
		return false
	_fix(0.0)
	return true


## Comando: reparación de emergencia gratis (solo averiado y sin dinero). Deja el taxi andando
## con el desgaste en el umbral.
func emergency_repair() -> bool:
	if not needs_emergency_repair():
		return false
	_fix(WearRules.emergency_wear(GameState.wear, _threshold()))
	return true


## Comando: reparar ya sin cobrar dinero (lo usa GoldShop, que cobra en lingotes).
func repair_now() -> void:
	_fix(0.0)


func _fix(new_wear: float) -> void:
	GameState.broken = false
	_set_wear(new_wear)
	EventBus.taxi_repaired.emit()


func _on_order_accepted(_order: Order) -> void:
	_breakdown_pending = WearRules.rolls_breakdown(
		GameState.wear, _threshold(), Config.get_float("wear", "breakdown_chance"), _rng
	)


func _on_trip_picked_up(_trip: Trip) -> void:
	if not _breakdown_pending:
		return
	_breakdown_pending = false
	GameState.broken = true
	EventBus.taxi_broke_down.emit()


func _on_trip_completed(_trip: Trip, _on_time: bool) -> void:
	_breakdown_pending = false
	var wear: float = current_spec().wear_per_trip * (1.0 - Shops.effect("repair"))
	_set_wear(WearRules.add(GameState.wear, wear))


## Cobra la renta del taxi alquilado por cada tick de juego activo.
func _charge_rent(seconds: float) -> void:
	if not has_car() or GameState.car_owned:
		return
	var charge: RentCharge = CarCatalog.charge_rent(
		GameState.money.to_float(), GameState.rent_debt, current_spec().rent_per_minute, seconds
	)
	GameState.rent_debt = charge.debt
	if charge.paid > 0.0:
		GameState.try_spend(BigNumber.from_float(charge.paid))


func _set_wear(value: float) -> void:
	GameState.wear = value
	EventBus.wear_changed.emit(value)


func _threshold() -> float:
	return Config.get_float("wear", "risk_threshold")
