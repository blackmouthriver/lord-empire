extends Node
## Gestor de la guerra de precios (HU-33), el duelo del capítulo 2: durante un fin de semana de
## juego los pedidos pagan menos pero salen más seguido, y gana quien haga más viajes: la
## empresa del jugador (él y sus conductores) o el Grupo Salgado. Si pierde, hay revancha.
##
## Flujo: trip_completed / driver_delivered / rival_score_changed -> PriceWars -> EventBus;
## victoria -> Chapters.

var _war: PriceWar = null
var _chapter_index: int = -1
var _last_rival: int = 0


func _ready() -> void:
	EventBus.trip_completed.connect(_on_trip_completed)
	EventBus.driver_delivered.connect(
		func(_amount: BigNumber, _at: Vector2) -> void: _add_player(1)
	)
	EventBus.rival_score_changed.connect(_on_rival_score)
	EventBus.sim_ticked.connect(advance)
	start()


## Sin guerra en curso (partida nueva o al cargar: una guerra a medias se repite después).
func start() -> void:
	var was_running: bool = _war != null
	_war = null
	_chapter_index = -1
	if was_running:
		Weather.apply_to_board(GameState.order_board)


## La guerra en curso; null si no hay.
func war() -> PriceWar:
	return _war


## Cuánto pagan los pedidos (1 si no hay guerra).
func pay_factor() -> float:
	return 1.0 if _war == null else Config.get_float("price_war", "pay_factor")


## Cuánto se acorta la espera entre pedidos (1 si no hay guerra).
func spawn_factor() -> float:
	return 1.0 if _war == null else Config.get_float("price_war", "spawn_factor")


## Si toca, empieza la guerra del capítulo. true si empezó.
func try_start() -> bool:
	var spec: DuelSpec = Chapters.due_duel()
	if spec == null or spec.kind != DuelSpec.Kind.PRICE_WAR or _war != null:
		return false
	var day_s: float = Config.get_float("housing", "day_minutes") * 60.0
	_war = PriceWar.new(spec.duration_days * day_s)
	_chapter_index = GameState.chapter_index
	_last_rival = Rivals.rival_trips_today()
	Weather.apply_to_board(GameState.order_board)
	EventBus.price_war_started.emit(_war.duration_s)
	return true


## Avanza seconds de juego; al terminar decide quién ganó.
func advance(seconds: float) -> void:
	if _war == null or _war.advance(seconds) == PriceWar.Result.RUNNING:
		return
	var won: bool = _war.result() == PriceWar.Result.WON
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


func _on_trip_completed(_trip: Trip, _on_time: bool) -> void:
	if _war != null:
		_add_player(1)
	else:
		try_start()


func _add_player(count: int) -> void:
	if _war != null:
		_war.add_player(count)


func _on_rival_score(_player: int, rival: int) -> void:
	if _war != null:
		_war.add_rival(PriceWar.rival_delta(_last_rival, rival))
	_last_rival = rival
