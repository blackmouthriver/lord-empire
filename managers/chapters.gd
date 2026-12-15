extends Node
## Gestor de los capítulos de la historia (HU-29): cuenta los viajes del jugador y, cuando toca,
## lanza el siguiente momento del capítulo (sus viñetas y su caída o premio).
##
## Flujo: trip_completed / leveled_up -> Chapters -> GameState -> EventBus -> escenas.

const DATA_PATH: String = "res://data/story/chapters.json"

var _book: ChapterBook = null


func _ready() -> void:
	var data: Dictionary = Config.load_json(DATA_PATH)
	var list: Variant = data.get("chapters")
	var max_panels: int = int(Config.get_float("story", "chapter_max_panels"))
	_book = ChapterBook.from_list(list if list is Array else [], max_panels)
	if _book == null:
		push_error("Los capítulos de %s no son válidos." % DATA_PATH)
	EventBus.trip_completed.connect(_on_trip_completed)
	EventBus.leveled_up.connect(func(_level: int, _stage: bool) -> void: check())
	start()


## Partida nueva: la historia empieza en el capítulo 1.
func start() -> void:
	restore(0, 0, 0)


## Carga el avance de una partida guardada (lo usa SaveGame). Un avance raro vuelve a cero.
func restore(chapter_index: int, beat_index: int, trips: int) -> void:
	var valid: bool = _book != null and _book.is_valid_progress(chapter_index, beat_index, trips)
	GameState.chapter_index = chapter_index if valid else 0
	GameState.chapter_beat = beat_index if valid else 0
	GameState.chapter_trips = trips if valid else 0


## El libro de capítulos.
func book() -> ChapterBook:
	return _book


## Capítulo en curso; null si la historia ya terminó o no hay datos.
func current() -> Chapter:
	return null if _book == null else _book.chapter(GameState.chapter_index)


## Si toca, lanza el siguiente momento: aplica la caída o el premio y avisa. true si lanzó uno.
func check() -> bool:
	var chapter: Chapter = current()
	# La historia espera a que se elija cómo reconstruir la panadería (HU-32).
	if chapter == null or Business.is_waiting_choice():
		return false
	if not chapter.is_due(GameState.chapter_beat, GameState.chapter_trips, GameState.level):
		return false
	var beat_index: int = GameState.chapter_beat
	var beat: ChapterBeat = chapter.beats[beat_index]
	var lost: float = 0.0
	if beat.is_fall():
		var max_fraction: float = Config.get_float("story", "max_loss_fraction")
		lost = Chapter.loss(GameState.money.to_float(), beat.loss_fraction, max_fraction)
		if lost > 0.0:
			GameState.try_spend(BigNumber.from_float(lost))
	Rewards.grant(beat.reward)
	var chapter_index: int = GameState.chapter_index
	var next: Array[int] = _book.advance(chapter_index, beat_index)
	GameState.chapter_index = next[0]
	GameState.chapter_beat = next[1]
	GameState.chapter_trips = 0
	EventBus.chapter_beat_reached.emit(chapter_index, beat_index, lost, beat.reward)
	return true


func _on_trip_completed(_trip: Trip, _on_time: bool) -> void:
	if current() == null:
		return
	GameState.chapter_trips += 1
	check()


## Duelo del capítulo en curso si toca jugarlo ya (faltan solo el duelo y pasaron sus viajes);
## null si no.
func due_duel() -> DuelSpec:
	var chapter: Chapter = current()
	if chapter == null or not chapter.is_duel_pending(GameState.chapter_beat):
		return null
	return chapter.duel if GameState.chapter_trips >= chapter.duel.after_trips else null


## Comando de Duels: se ganó el duelo; la historia pasa al siguiente capítulo.
func finish_duel() -> void:
	var chapter: Chapter = current()
	if chapter == null or not chapter.is_duel_pending(GameState.chapter_beat):
		return
	var next: Array[int] = _book.after_duel(GameState.chapter_index)
	GameState.chapter_index = next[0]
	GameState.chapter_beat = next[1]
	GameState.chapter_trips = 0


## Comando de Duels: se perdió el duelo; la revancha espera otra vez sus viajes.
func restart_duel_wait() -> void:
	GameState.chapter_trips = 0
