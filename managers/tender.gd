extends Node
## Duelo del capítulo 4 (HU-44): la licitación de la alcaldía por el transporte del aeropuerto.
## Mientras dura se cuentan los viajes de la empresa del jugador (él y sus conductores) y los de
## Salgado; al cerrar, la alcaldía suma también barrios y reputación. Si pierde, hay revancha.
##
## Flujo: trip_completed / driver_delivered / rival_score_changed / sim_ticked -> Tender ->
## TenderDuel (core) -> EventBus; victoria -> Chapters. Una licitación a medias no se guarda.

var _tender: TenderDuel = null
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


## Sin licitación en curso.
func start() -> void:
	_tender = null
	_chapter_index = -1


## La licitación en curso; null si no hay.
func tender() -> TenderDuel:
	return _tender


## Puntaje del jugador para la alcaldía con lo que lleva.
func player_score() -> float:
	var trips: int = 0 if _tender == null else _tender.player_trips
	var districts: int = Zones.board().count_of(ZoneBoard.Owner.PLAYER)
	return TenderDuel.score(trips, districts, GameState.reputation, Config.get_section("tender"))


## Puntaje de Salgado para la alcaldía con lo que lleva.
func rival_score() -> float:
	var trips: int = 0 if _tender == null else _tender.rival_trips
	var districts: int = Zones.board().count_of(ZoneBoard.rival_owner(_salgado()))
	var reputation: int = int(Config.get_float("tender", "rival_reputation"))
	return TenderDuel.score(trips, districts, reputation, Config.get_section("tender"))


## Si toca, abre la licitación del capítulo. true si empezó.
func try_start() -> bool:
	var spec: DuelSpec = Chapters.due_duel()
	if spec == null or spec.kind != DuelSpec.Kind.TENDER or _tender != null:
		return false
	_tender = TenderDuel.new(spec.duration_days * Housing.day_seconds())
	_chapter_index = GameState.chapter_index
	_last_rival = Rivals.rival_trips_today()
	EventBus.tender_started.emit(_tender.duration_s)
	return true


## Avanza seconds de juego; al cerrar decide quién gana.
func advance(seconds: float) -> void:
	if _tender == null or not _tender.advance(seconds):
		return
	var won: bool = _tender.result(player_score(), rival_score()) == TenderDuel.Result.WON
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
	if _tender != null:
		_add_player(1)
	else:
		try_start()


func _add_player(count: int) -> void:
	if _tender != null:
		_tender.add_player(count)


func _on_rival_score(_player: int, rival: int) -> void:
	if _tender != null:
		_tender.add_rival(PriceWar.rival_delta(_last_rival, rival))
	_last_rival = rival


func _salgado() -> int:
	for index: int in Rivals.companies().size():
		if Rivals.company(index).id == Rivals.COMPANY:
			return index
	return 0
