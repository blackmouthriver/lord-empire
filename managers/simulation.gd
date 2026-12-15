extends Node
## Gestor de la simulación: avanza la economía pasiva en ticks fijos (10 por segundo).
##
## Los gestores registran fuentes de ingreso o gasto (conductores, negocios, alquiler).
## Las ganancias offline (HU-12) usarán el mismo EconomySim en pasos grandes.

var _accumulator: TickAccumulator
var _economy: EconomySim = EconomySim.new()
var _ticks_run: int = 0


func _ready() -> void:
	_accumulator = TickAccumulator.new(
		int(Config.get_float("sim", "ticks_per_second")),
		int(Config.get_float("sim", "max_ticks_per_frame"))
	)


func _process(delta: float) -> void:
	if Profile.has_name():
		run_ticks(_accumulator.add(delta))


## Corre count ticks fijos.
func run_ticks(count: int) -> void:
	var tick_s: float = _accumulator.tick_seconds()
	for i: int in count:
		_tick(tick_s)


## Cuántos ticks se han corrido desde que arrancó el juego.
func ticks_run() -> int:
	return _ticks_run


## Registra una fuente de ingreso o gasto pasivo.
func add_source(source: IncomeSource) -> void:
	_economy.add_source(source)


## Quita una fuente por id.
func remove_source(source_id: String) -> void:
	_economy.remove_source(source_id)


## La economía pasiva que se simula (para ganancias offline y pruebas).
func economy() -> EconomySim:
	return _economy


func _tick(tick_s: float) -> void:
	_ticks_run += 1
	var updated: BigNumber = _economy.step(GameState.money, tick_s)
	if updated.compare(GameState.money) != 0:
		GameState.money = updated
		EventBus.money_changed.emit(updated)
	EventBus.sim_ticked.emit(tick_s)
