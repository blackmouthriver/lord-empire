extends Node
## Gestor del taxi del jugador (HU-07): desgaste por viaje, averías y reparación.
##
## Flujo: escena -> repair() -> WearRules (core) -> GameState -> EventBus.
## Al aceptar un pedido tira el dado de avería; si sale, el taxi falla al recoger al pasajero
## (a mitad de carrera) y el viaje se pierde.

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _breakdown_pending: bool = false


func _ready() -> void:
	_rng.randomize()
	EventBus.order_accepted.connect(_on_order_accepted)
	EventBus.trip_picked_up.connect(_on_trip_picked_up)
	EventBus.trip_completed.connect(_on_trip_completed)
	start()


## Partida nueva: taxi sin desgaste.
func start() -> void:
	_breakdown_pending = false
	GameState.broken = false
	_set_wear(0.0)


## Carga el desgaste de una partida guardada (lo usa SaveGame).
func restore(wear: float, broken: bool) -> void:
	_breakdown_pending = false
	GameState.broken = broken
	_set_wear(wear)


## Cambia el azar de las averías (las pruebas pasan uno con semilla).
func set_rng(rng: RandomNumberGenerator) -> void:
	_rng = rng


## true si el desgaste pasó el umbral: puede fallar a mitad de carrera.
func is_risky() -> bool:
	return WearRules.is_risky(GameState.wear, _threshold())


## Lo que cuesta reparar ahora.
func repair_cost() -> BigNumber:
	return WearRules.repair_cost(GameState.wear, Config.get_float("wear", "repair_cost"))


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
	_set_wear(WearRules.add(GameState.wear, Config.get_float("wear", "per_trip")))


func _set_wear(value: float) -> void:
	GameState.wear = value
	EventBus.wear_changed.emit(value)


func _threshold() -> float:
	return Config.get_float("wear", "risk_threshold")
