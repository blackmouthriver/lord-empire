extends Node
## Capítulo 3 "La flotilla" (HU-43): en la caída del capítulo Salgado se lleva a los mejores
## conductores, y en el duelo el jugador debe retener a su equipo mientras Salgado ofrece más.
##
## Flujo: chapter_beat_reached / trip_completed / sim_ticked -> Retention -> RetentionDuel (core)
## -> EventBus; la escena manda keep(). Victoria -> Chapters. Un duelo a medias no se guarda.

const POACH_ACTION: String = "poach_best"

var _duel: RetentionDuel = null
var _chapter_index: int = -1
## Conductor al que Salgado le hizo la oferta abierta.
var _target: FleetDriver = null
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	EventBus.chapter_beat_reached.connect(_on_chapter_beat)
	EventBus.trip_completed.connect(func(_trip: Trip, _on_time: bool) -> void: try_start())
	EventBus.sim_ticked.connect(advance)
	start()


## Sin duelo en curso.
func start() -> void:
	_duel = null
	_chapter_index = -1
	_target = null


## Cambia el azar (las pruebas pasan uno con semilla).
func set_rng(rng: RandomNumberGenerator) -> void:
	_rng = rng


## El duelo en curso; null si no hay.
func duel() -> RetentionDuel:
	return _duel


## true si Salgado tiene una oferta abierta por un conductor.
func has_offer() -> bool:
	return _duel != null and _duel.offer_active and _target != null


## Nombre del conductor de la oferta abierta ("" si no tiene o no hay oferta).
func offer_driver_name() -> String:
	return _target.profile.name if has_offer() else ""


## Lo que cuesta igualar la oferta abierta.
func counter_cost() -> float:
	return RetentionDuel.counter_cost(
		Fleet.salary_per_hour(), Config.get_float("retention", "counter_hours")
	)


## Si toca, empieza el duelo del capítulo (hace falta al menos un conductor). true si empezó.
func try_start() -> bool:
	var spec: DuelSpec = Chapters.due_duel()
	if spec == null or spec.kind != DuelSpec.Kind.RETENTION or _duel != null:
		return false
	if _fleet_drivers().is_empty():
		return false
	_duel = RetentionDuel.new(
		spec.duration_days * Housing.day_seconds(),
		Config.get_float("retention", "offer_every_s"),
		Config.get_float("retention", "offer_window_s"),
		int(Config.get_float("retention", "max_lost"))
	)
	_chapter_index = GameState.chapter_index
	EventBus.retention_started.emit(_duel.duration_s)
	return true


## Comando: igualar la oferta de Salgado. false si no hay oferta o no alcanza el dinero.
func keep() -> bool:
	if not has_offer() or not GameState.try_spend(BigNumber.from_float(counter_cost())):
		return false
	_duel.keep()
	_target = null
	return true


## Avanza seconds de juego: ofertas nuevas, ofertas vencidas y el final del duelo.
func advance(seconds: float) -> void:
	if _duel == null:
		return
	match _duel.advance(seconds):
		RetentionDuel.Step.NEW_OFFER:
			_make_offer()
		RetentionDuel.Step.OFFER_EXPIRED:
			_lose_target()
	if _duel.result() != RetentionDuel.Result.RUNNING:
		_finish(_duel.result() == RetentionDuel.Result.WON)


func _make_offer() -> void:
	var drivers: Array[FleetDriver] = _fleet_drivers()
	if drivers.is_empty():
		_duel.cancel_offer()
		return
	_target = drivers[_rng.randi_range(0, drivers.size() - 1)]
	EventBus.retention_offer.emit(_target.profile.name)


func _lose_target() -> void:
	var index: int = GameState.drivers.find(_target)
	_target = null
	if index >= 0:
		GameState.drivers.remove_at(index)
		EventBus.driver_left.emit(false)


func _finish(won: bool) -> void:
	var chapter_index: int = _chapter_index
	start()
	if won:
		var chapter: Chapter = Chapters.book().chapter(chapter_index)
		if chapter != null and chapter.duel != null:
			Rewards.grant(chapter.duel.reward)
		Chapters.finish_duel()
	else:
		Chapters.restart_duel_wait()
	EventBus.duel_finished.emit(won, chapter_index)


## Caída del capítulo 3: Salgado se lleva a los mejores conductores de la flotilla, pero
## siempre deja al menos uno (nunca se lleva al chofer del jugador).
func _on_chapter_beat(chapter_index: int, beat_index: int, _lost: float, _reward: Reward) -> void:
	var chapter: Chapter = Chapters.book().chapter(chapter_index)
	if chapter == null or beat_index >= chapter.size():
		return
	if chapter.beats[beat_index].action != POACH_ACTION:
		return
	var drivers: Array[FleetDriver] = _fleet_drivers()
	drivers.sort_custom(
		func(a: FleetDriver, b: FleetDriver) -> bool: return a.profile.tier > b.profile.tier
	)
	var count: int = mini(int(Config.get_float("retention", "poach_count")), drivers.size() - 1)
	for i: int in maxi(count, 0):
		GameState.drivers.erase(drivers[i])
		EventBus.driver_left.emit(false)


func _fleet_drivers() -> Array[FleetDriver]:
	var result: Array[FleetDriver] = []
	for driver: FleetDriver in GameState.drivers:
		if driver.seat == ChauffeurRules.Seat.FLEET:
			result.append(driver)
	return result
