extends Node
## Gestor de la evolución del personaje: experiencia, nivel, etapa y apariencia.


func _ready() -> void:
	EventBus.trip_completed.connect(_on_trip_completed)
	start()


## Partida nueva: nivel 1 sin experiencia.
func start() -> void:
	GameState.level = 1
	GameState.xp = 0.0
	_announce_xp()


## Carga nivel y experiencia de una partida guardada (lo usa SaveGame).
func restore(level: int, xp: float) -> void:
	GameState.level = level
	GameState.xp = xp
	_announce_xp()


## Suma experiencia y avisa si se subió de nivel o de etapa.
func add_xp(amount: float) -> void:
	var stage_before: int = stage()
	var result: LevelResult = Leveling.add_xp(
		GameState.level, GameState.xp, amount, _base(), _growth()
	)
	GameState.level = result.level
	GameState.xp = result.xp
	_announce_xp()
	if result.levels_gained > 0:
		EventBus.leveled_up.emit(result.level, stage() != stage_before)


## Fracción de la barra del nivel actual.
func progress_ratio() -> float:
	return Leveling.progress_ratio(GameState.level, GameState.xp, _base(), _growth())


## Etapa actual (0 = taxista novato).
func stage() -> int:
	return Career.stage_for(GameState.level, Config.get_int_array("career", "stage_levels"))


## Apariencia actual del personaje (0 inicial, 1 segunda).
func look() -> int:
	return Career.look_for(GameState.level, int(Config.get_float("xp", "second_look_level")))


## Texto de la etapa actual: kind es "TITLE", "HOME" o "CAR".
func stage_text(kind: String) -> String:
	return tr("STAGE_%s_%d" % [kind, stage() + 1])


func _on_trip_completed(_trip: Trip, _on_time: bool) -> void:
	add_xp(Config.get_float("xp", "per_trip"))


func _announce_xp() -> void:
	EventBus.xp_changed.emit(GameState.level, progress_ratio())


func _base() -> float:
	return Config.get_float("xp", "level_base")


func _growth() -> float:
	return Config.get_float("xp", "level_growth")
