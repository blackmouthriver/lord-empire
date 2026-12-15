class_name ProgressionSnapshot
extends RefCounted
## Parte del guardado que agrega la fase 2 en adelante: marcador del rival (HU-23), tiempo de
## juego (HU-24), recompensa diaria y lingotes (HU-25), retos (HU-26), pasajeros (HU-28),
## capítulos (HU-29) y mejoras de la empresa (HU-31).
## GameSnapshot la escribe y la lee dentro del mismo diccionario.

## Marcador del día contra el rival: segundos del día y viajes de cada empresa.
var rival_elapsed_s: float = 0.0
var rival_player_trips: int = 0
var rival_trips: int = 0
## Segundos de juego activo: de aquí salen la hora y el clima.
var game_time_s: float = 0.0
## Recompensa diaria y lingotes.
var daily_last_day: int = -1
var daily_streak: int = 0
var gold_bars: int = 0
## Retos diarios: día y retos como diccionarios ({id, target, progress, claimed}).
var challenges_day: int = -1
var challenges: Array[Dictionary] = []
## Pasajeros recurrentes: id -> viajes hechos y viajes desde el último especial.
var passenger_progress: Dictionary = {}
var trips_since_special: int = 0
## Capítulos de la historia (HU-29): capítulo, momento y viajes desde el último momento.
var chapter_index: int = 0
var chapter_beat: int = 0
var chapter_trips: int = 0
## Mejoras de la empresa (HU-31): id de rama -> nivel.
var company_upgrades: Dictionary = {}


## Agrega sus secciones al diccionario del guardado.
func write(into: Dictionary) -> void:
	into["rival"] = {
		"elapsed_s": rival_elapsed_s,
		"player_trips": rival_player_trips,
		"rival_trips": rival_trips,
	}
	into["world"] = {"game_time_s": game_time_s}
	into["rewards"] = {
		"daily_last_day": daily_last_day,
		"daily_streak": daily_streak,
		"gold": gold_bars,
		"challenges_day": challenges_day,
		"challenges": challenges.duplicate(true),
	}
	into["passengers"] = {
		"progress": passenger_progress.duplicate(), "trips_since": trips_since_special
	}
	into["chapters"] = {"chapter": chapter_index, "beat": chapter_beat, "trips": chapter_trips}
	into["company"] = {"upgrades": company_upgrades.duplicate()}


## Lee sus secciones del guardado; false si alguna falta o está mal formada.
func read(data: Dictionary) -> bool:
	var world: Dictionary = GameSnapshot.section(data, "world")
	if not _read_rival(GameSnapshot.section(data, "rival"), world):
		return false
	if not _read_rewards(GameSnapshot.section(data, "rewards")):
		return false
	if not _read_passengers(GameSnapshot.section(data, "passengers")):
		return false
	if not _read_chapters(GameSnapshot.section(data, "chapters")):
		return false
	var upgrades: Variant = GameSnapshot.section(data, "company").get("upgrades")
	if not upgrades is Dictionary:
		return false
	var stored: Dictionary = upgrades
	company_upgrades = stored.duplicate()
	return true


## Lee el avance de los capítulos (HU-29); false si está mal formado. Que tenga sentido lo
## revisa ChapterBook al cargar.
func _read_chapters(chapters: Dictionary) -> bool:
	var numbers: Dictionary[String, float] = SaveFields.numbers(
		chapters, ["chapter", "beat", "trips"]
	)
	if numbers.is_empty():
		return false
	chapter_index = int(numbers["chapter"])
	chapter_beat = int(numbers["beat"])
	chapter_trips = int(numbers["trips"])
	return true


## Lee el avance de los pasajeros recurrentes (HU-28); false si está mal formado. Que los ids
## y números tengan sentido lo revisa PassengerBook al cargar.
func _read_passengers(passengers: Dictionary) -> bool:
	var progress: Variant = passengers.get("progress")
	var trips: Variant = passengers.get("trips_since")
	if not progress is Dictionary or not SaveFields.is_number(trips):
		return false
	var stored: Dictionary = progress
	passenger_progress = stored.duplicate()
	var trips_value: float = trips
	trips_since_special = int(trips_value)
	return true


## Lee la racha diaria, los lingotes (HU-25) y los retos (HU-26); false si están mal formados.
## Cada reto lo revisa después ChallengeCatalog.restore.
func _read_rewards(rewards: Dictionary) -> bool:
	var numbers: Dictionary[String, float] = SaveFields.numbers(
		rewards, ["daily_last_day", "daily_streak", "gold", "challenges_day"]
	)
	var list: Variant = rewards.get("challenges")
	if numbers.is_empty() or not list is Array:
		return false
	daily_last_day = int(numbers["daily_last_day"])
	daily_streak = int(numbers["daily_streak"])
	gold_bars = int(numbers["gold"])
	challenges_day = int(numbers["challenges_day"])
	var stored: Array = list
	for item: Variant in stored:
		if not item is Dictionary:
			return false
		challenges.append(item)
	return true


## Lee el marcador del rival (HU-23) y el tiempo de juego (HU-24); false si están mal formados.
func _read_rival(rival: Dictionary, world: Dictionary) -> bool:
	var numbers: Dictionary[String, float] = SaveFields.numbers(
		rival, ["elapsed_s", "player_trips", "rival_trips"]
	)
	if numbers.is_empty():
		return false
	var time: Dictionary[String, float] = SaveFields.numbers(world, ["game_time_s"])
	if time.is_empty():
		return false
	game_time_s = time["game_time_s"]
	rival_elapsed_s = numbers["elapsed_s"]
	rival_player_trips = int(numbers["player_trips"])
	rival_trips = int(numbers["rival_trips"])
	return true
