extends Node
## Mantenimiento de los taxis de la flotilla (HU-53): cada viaje gasta las piezas del taxi de
## ese conductor; una pieza gastada lo vuelve lento o lo puede dañar. Un taxi dañado no
## trabaja (el conductor sigue cobrando) hasta repararlo. Se maneja desde la sede.
##
## Flujo: Fleet (viaje entregado) -> after_trip(); escena -> repair()/replace_part() -> EventBus.

var _rules: CarMaintenance = null
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rules = CarMaintenance.from_dict(Config.get_section("fleet_maintenance"))
	assert(_rules != null, "[fleet_maintenance] mal formado en config/balance.json")
	_rng.randomize()


## Reglas de mantenimiento.
func rules() -> CarMaintenance:
	return _rules


## Cambia el azar de los daños (las pruebas pasan uno con semilla).
func set_rng(rng: RandomNumberGenerator) -> void:
	_rng = rng


## Desgaste de las piezas del taxi del conductor index; vacío si no existe.
func wears(index: int) -> Dictionary[String, float]:
	var driver: FleetDriver = _driver(index)
	return driver.wears.duplicate() if driver != null else {}


## true si el taxi del conductor index está dañado.
func is_broken(index: int) -> bool:
	var driver: FleetDriver = _driver(index)
	return driver != null and driver.broken


## Un viaje más del taxi de driver: gasta las piezas (menos con el taller propio, HU-39) y
## puede dañarlo si can_break. true si se dañó en este viaje.
func after_trip(driver: FleetDriver, can_break: bool = true) -> bool:
	if driver.wears.is_empty():
		driver.wears = _rules.new_wears()
	var chance: float = _rules.breakdown_chance(driver.wears)
	driver.wears = _rules.after_trip(driver.wears, 1.0 - Shops.effect("repair"))
	if not can_break or _rng.randf() >= chance:
		return false
	driver.broken = true
	return true


## Factor de velocidad del taxi de driver por sus piezas (1 = normal).
func speed_factor(driver: FleetDriver) -> float:
	return _rules.speed_factor(driver.wears) if not driver.wears.is_empty() else 1.0


## Comando: reparar el taxi dañado del conductor index. false si no estaba dañado o no alcanza.
func repair(index: int) -> bool:
	var driver: FleetDriver = _driver(index)
	if driver == null or not driver.broken:
		return false
	if not GameState.try_spend(BigNumber.from_float(_cost(_rules.repair_cost))):
		return false
	driver.broken = false
	EventBus.fleet_taxi_changed.emit(index)
	return true


## Comando: cambiar una pieza del taxi del conductor index (queda nueva). false si no existe,
## ya está nueva o no alcanza el dinero.
func replace_part(index: int, part_id: String) -> bool:
	var driver: FleetDriver = _driver(index)
	if driver == null or not part_id in _rules.part_ids():
		return false
	if driver.wears.get(part_id, 0.0) <= 0.0:
		return false
	if not GameState.try_spend(BigNumber.from_float(_cost(_rules.part_cost(part_id)))):
		return false
	driver.wears[part_id] = 0.0
	Fleet.apply_company()
	EventBus.fleet_taxi_changed.emit(index)
	return true


## Precio con el descuento del taller propio (HU-39).
func price_of(amount: float) -> float:
	return _cost(amount)


func _cost(amount: float) -> float:
	return roundf(amount * (1.0 - Shops.effect("repair")))


func _driver(index: int) -> FleetDriver:
	if index < 0 or index >= GameState.drivers.size():
		return null
	return GameState.drivers[index]
