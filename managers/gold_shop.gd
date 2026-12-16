extends Node
## Usos de los lingotes (HU-64): reparar el taxi y llenar el tanque al instante, comprar horas
## offline extra y pinturas para el taxi (solo cosméticas). Precios en `[gold]`.
##
## Flujo: GoldPanel -> comando -> GoldRules (core) -> GameState -> EventBus -> escenas.

var _rules: GoldRules = GoldRules.new()


func _ready() -> void:
	_rules = GoldRules.from_dict(Config.get_section("gold"))
	start()


## Partida nueva: sin horas extra y solo la pintura de fábrica.
func start() -> void:
	restore(0, [], _rules.default_paint())


## Carga lo guardado (lo usa SaveGame). Pinturas que no existen se descartan.
func restore(offline_hours: int, paints: Array, paint: String) -> void:
	GameState.gold_offline_hours = clampi(offline_hours, 0, _rules.offline_max_extra_hours)
	GameState.owned_paints = [_rules.default_paint()]
	for id: Variant in paints:
		if _rules.has_paint(str(id)) and not GameState.owned_paints.has(str(id)):
			GameState.owned_paints.append(str(id))
	GameState.taxi_paint = paint if GameState.owned_paints.has(paint) else _rules.default_paint()
	EventBus.paint_changed.emit(GameState.taxi_paint)


## Reglas de los lingotes.
func rules() -> GoldRules:
	return _rules


## true si hay algo que reparar en el taxi y alcanzan los lingotes.
func can_repair() -> bool:
	var worn: bool = GameState.broken or not Garage.repair_cost().is_zero()
	return worn and _has(_rules.repair_cost)


## Comando: reparar el taxi ya, pagando con lingotes.
func instant_repair() -> bool:
	if not can_repair():
		return false
	_spend(_rules.repair_cost)
	Garage.repair_now()
	return true


## true si al tanque le falta gasolina y alcanzan los lingotes.
func can_refuel() -> bool:
	return GameState.fuel < Economy.tank_liters() and _has(_rules.refuel_cost)


## Comando: llenar el tanque donde esté el taxi, pagando con lingotes.
func instant_refuel() -> bool:
	if not can_refuel():
		return false
	_spend(_rules.refuel_cost)
	Economy.fill_tank()
	return true


## Lingotes de la próxima hora offline; -1 si ya llegó al tope.
func offline_hour_cost() -> int:
	return _rules.next_offline_hour_cost(GameState.gold_offline_hours)


## Comando: sumar una hora al tope de las ganancias offline.
func buy_offline_hour() -> bool:
	var cost: int = offline_hour_cost()
	if cost < 0 or not _has(cost):
		return false
	_spend(cost)
	GameState.gold_offline_hours += 1
	return true


## Horas offline compradas con lingotes.
func extra_offline_hours() -> int:
	return GameState.gold_offline_hours


## Comando: comprar la pintura id (o elegirla si ya es suya).
func buy_paint(id: String) -> bool:
	if not _rules.has_paint(id):
		return false
	if not GameState.owned_paints.has(id):
		if not _has(_rules.paint_cost(id)):
			return false
		_spend(_rules.paint_cost(id))
		GameState.owned_paints.append(id)
	GameState.taxi_paint = id
	EventBus.paint_changed.emit(id)
	return true


## Regala la pintura id (premio del pase, HU-66): queda comprada pero no se pone sola.
## false si no existe o ya era suya.
func give_paint(id: String) -> bool:
	if not _rules.has_paint(id) or GameState.owned_paints.has(id):
		return false
	GameState.owned_paints.append(id)
	EventBus.paint_changed.emit(GameState.taxi_paint)
	return true


## Color del taxi del jugador.
func paint_color() -> Color:
	return _rules.paint_color(GameState.taxi_paint)


func _has(cost: int) -> bool:
	return GameState.gold_bars >= cost


func _spend(cost: int) -> void:
	GameState.gold_bars -= cost
	EventBus.gold_changed.emit(GameState.gold_bars)
