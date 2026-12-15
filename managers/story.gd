extends Node
## Gestor de la historia (HU-09): el prólogo en viñetas desde data/story/ y la marca de visto.
##
## Flujo: escena -> mark_prologue_seen() -> GameState -> EventBus.

const PROLOGUE_PATH: String = "res://data/story/prologue.json"

var _prologue: StorySequence = null


func _ready() -> void:
	var max_panels: int = int(Config.get_float("story", "prologue_max_panels"))
	_prologue = StorySequence.from_dict(Config.load_json(PROLOGUE_PATH), max_panels)
	if _prologue == null:
		push_error("El prólogo de %s no es válido." % PROLOGUE_PATH)
	start()


## Partida nueva: el prólogo todavía no se vio.
func start() -> void:
	GameState.prologue_seen = false


## Carga la marca de una partida guardada (lo usa SaveGame).
func restore(prologue_seen: bool) -> void:
	GameState.prologue_seen = prologue_seen


## Las viñetas del prólogo; null si los datos están mal.
func prologue() -> StorySequence:
	return _prologue


## true si toca mostrar el prólogo: hay prólogo y no se ha visto.
func should_show_prologue() -> bool:
	return _prologue != null and not GameState.prologue_seen


## Comando: el prólogo terminó (o se saltó).
func mark_prologue_seen() -> void:
	if GameState.prologue_seen:
		return
	GameState.prologue_seen = true
	EventBus.prologue_seen.emit()
