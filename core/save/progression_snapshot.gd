class_name ProgressionSnapshot
extends RefCounted
## Parte del guardado que agrega la fase 2 en adelante: marcador del rival (HU-23), tiempo de
## juego (HU-24), recompensa diaria y lingotes (HU-25), retos (HU-26), pasajeros (HU-28),
## capítulos (HU-29), mejoras de la empresa (HU-31), la panadería (HU-32) y el dominio por
## zonas (HU-35) y los negocios (HU-37).
## GameSnapshot la escribe y la lee dentro del mismo diccionario.

## Marcador del día contra el rival: segundos del día y viajes de cada empresa.
var rival_elapsed_s: float = 0.0
var rival_player_trips: int = 0
var rival_trips: int = 0
## Viajes de hoy de cada empresa rival (HU-55); vacío en guardados viejos.
var rival_company_trips: PackedInt32Array = PackedInt32Array()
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
## Nivel de la sede de la empresa (HU-49).
var hq_level: int = 0
## Panadería (HU-32): estado, deuda del préstamo y segundos sin pagar.
var bakery_state: int = 0
var bakery_loan_left: float = 0.0
var bakery_pending_s: float = 0.0
## Dominio por zonas (HU-35): ZoneBoard.to_dict() y segundos de ingreso sin pagar.
var zone_board: Dictionary = {}
var zone_pending_s: float = 0.0
## Negocios (HU-37): id -> {level, price} y segundos de ingreso sin pagar.
var shops: Dictionary = {}
var shops_pending_s: float = 0.0
## Hegemonía (HU-56): cómo va cada rival, segundos del día en curso y si se ganó la ciudad.
var rival_standings: Array[RivalStanding] = []
var hegemony_elapsed_s: float = 0.0
var city_won: bool = false
## Negocios de los rivales (HU-61): id del negocio -> empresa; que calcen lo revisa RivalShops.
var rival_shops: Dictionary = {}
## Propiedades para arrendar (HU-40) y segundos del día en curso.
var rentals: Dictionary[String, RentalProperty] = {}
var rentals_elapsed_s: float = 0.0
## Familia (HU-41): último día de visita a doña Rosa y segundos que le quedan a su bono.
var rosa_last_visit_day: int = -1
var rosa_bonus_left_s: float = 0.0
## Garaje de colección (HU-45): carros, colecciones premiadas y retos cumplidos.
var collection_cars: Array[String] = []
var collection_sets: Array[String] = []
var collection_challenges: int = 0
## Sede congelada por la alcaldía (HU-44).
var hq_frozen: bool = false
## Trampas de Salgado (HU-42): la que viene (o null) y negocios cerrados (id -> días).
var rival_trick: RivalTrick = null
var closed_shops: Dictionary = {}


## Agrega sus secciones al diccionario del guardado.
func write(into: Dictionary) -> void:
	into["rival"] = {
		"elapsed_s": rival_elapsed_s,
		"player_trips": rival_player_trips,
		"rival_trips": rival_trips,
		"companies": Array(rival_company_trips),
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
	into["company"] = {
		"upgrades": company_upgrades.duplicate(), "hq": hq_level, "hq_frozen": hq_frozen
	}
	into["business"] = {
		"bakery": bakery_state, "loan_left": bakery_loan_left, "pending_s": bakery_pending_s
	}
	into["zones"] = {"board": zone_board.duplicate(true), "pending_s": zone_pending_s}
	into["shops"] = {"owned": shops.duplicate(true), "pending_s": shops_pending_s}
	var standings: Array = []
	for standing: RivalStanding in rival_standings:
		standings.append(standing.to_dict())
	into["hegemony"] = {
		"rivals": standings,
		"elapsed_s": hegemony_elapsed_s,
		"city_won": city_won,
		"shops": rival_shops.duplicate(),
	}
	var owned_rentals: Dictionary = {}
	for id: String in rentals:
		owned_rentals[id] = rentals[id].to_dict()
	into["rentals"] = {"owned": owned_rentals, "elapsed_s": rentals_elapsed_s}
	into["family"] = {"last_visit_day": rosa_last_visit_day, "bonus_left_s": rosa_bonus_left_s}
	into["collection"] = {
		"cars": Array(collection_cars),
		"sets": Array(collection_sets),
		"challenges": collection_challenges,
	}
	into["tricks"] = {
		"pending": rival_trick.to_dict() if rival_trick != null else null,
		"closed": closed_shops.duplicate(),
	}


## Lee sus secciones del guardado; false si alguna falta o está mal formada.
func read(data: Dictionary) -> bool:
	var world: Dictionary = GameSnapshot.section(data, "world")
	return (
		_read_rival(GameSnapshot.section(data, "rival"), world)
		and _read_rewards(GameSnapshot.section(data, "rewards"))
		and _read_passengers(GameSnapshot.section(data, "passengers"))
		and _read_chapters(GameSnapshot.section(data, "chapters"))
		and _read_company(GameSnapshot.section(data, "company"))
		and _read_business(GameSnapshot.section(data, "business"))
		and _read_zones(GameSnapshot.section(data, "zones"))
		and _read_shops(GameSnapshot.section(data, "shops"))
		and _read_hegemony(data.get("hegemony"))
		and _read_rentals(data.get("rentals"))
		and _read_family(data.get("family"))
		and _read_tricks(data.get("tricks"))
		and _read_collection(data.get("collection"))
	)


## Lee el garaje de colección (HU-45); los guardados de antes no lo traen.
func _read_collection(raw: Variant) -> bool:
	if raw == null:
		return true
	if not raw is Dictionary:
		return false
	var section: Dictionary = raw
	var cars: Variant = section.get("cars")
	var sets: Variant = section.get("sets")
	if (
		not cars is Array
		or not sets is Array
		or not SaveFields.is_number(section.get("challenges"))
	):
		return false
	for id: Variant in cars:
		if not id is String:
			return false
		collection_cars.append(id)
	for id: Variant in sets:
		if not id is String:
			return false
		collection_sets.append(id)
	collection_challenges = maxi(int(section["challenges"]), 0)
	return true


## Lee las trampas de Salgado (HU-42); los guardados de antes no las traen.
func _read_tricks(raw: Variant) -> bool:
	if raw == null:
		return true
	if not raw is Dictionary or not (raw as Dictionary).get("closed") is Dictionary:
		return false
	var section: Dictionary = raw
	var pending: Variant = section.get("pending")
	if pending != null:
		rival_trick = RivalTrick.from_dict(pending) if pending is Dictionary else null
		if rival_trick == null:
			return false
	for key: Variant in section["closed"]:
		var days: Variant = (section["closed"] as Dictionary)[key]
		if not SaveFields.is_number(days):
			return false
		closed_shops[str(key)] = int(days)
	return true


## Lee la familia (HU-41); los guardados de antes no la traen.
func _read_family(raw: Variant) -> bool:
	if raw == null:
		return true
	if not raw is Dictionary:
		return false
	var section: Dictionary = raw
	if not (
		SaveFields.is_number(section.get("last_visit_day"))
		and SaveFields.is_number(section.get("bonus_left_s"))
	):
		return false
	rosa_last_visit_day = maxi(int(section["last_visit_day"]), -1)
	rosa_bonus_left_s = maxf(float(section["bonus_left_s"]), 0.0)
	return true


## Lee las propiedades para arrendar (HU-40); los guardados de antes no las traen.
func _read_rentals(raw: Variant) -> bool:
	if raw == null:
		return true
	if not raw is Dictionary:
		return false
	var section: Dictionary = raw
	var owned: Variant = section.get("owned")
	if not owned is Dictionary or not SaveFields.is_number(section.get("elapsed_s")):
		return false
	for key: Variant in owned:
		var entry: Variant = (owned as Dictionary)[key]
		var property: RentalProperty = (
			RentalProperty.from_dict(entry) if entry is Dictionary else null
		)
		if property == null:
			return false
		rentals[str(key)] = property
	rentals_elapsed_s = maxf(float(section["elapsed_s"]), 0.0)
	return true


## Lee la hegemonía (HU-56); los guardados de antes no la traen y empiezan de cero.
func _read_hegemony(raw: Variant) -> bool:
	if raw == null:
		return true
	if not raw is Dictionary:
		return false
	var section: Dictionary = raw
	var rivals: Variant = section.get("rivals")
	var shops_now: Variant = section.get("shops", {})
	var shape_ok: bool = (
		rivals is Array
		and SaveFields.is_number(section.get("elapsed_s"))
		and section.get("city_won") is bool
		and shops_now is Dictionary
	)
	if not shape_ok:
		return false
	for entry: Variant in rivals:
		var standing: RivalStanding = (
			RivalStanding.from_dict(entry) if entry is Dictionary else null
		)
		if standing == null:
			return false
		rival_standings.append(standing)
	hegemony_elapsed_s = maxf(float(section["elapsed_s"]), 0.0)
	city_won = section["city_won"]
	rival_shops = (shops_now as Dictionary).duplicate()
	return true


## Lee los negocios (HU-37); que tengan sentido lo revisa Shops.
func _read_shops(section: Dictionary) -> bool:
	var owned: Variant = section.get("owned")
	var pending: Variant = section.get("pending_s")
	if not owned is Dictionary or not SaveFields.is_number(pending):
		return false
	var stored: Dictionary = owned
	shops = stored.duplicate(true)
	shops_pending_s = pending
	return true


## Lee el dominio por zonas (HU-35); que calce con los barrios lo revisa Zones.
func _read_zones(zones: Dictionary) -> bool:
	var stored: Variant = zones.get("board")
	var pending: Variant = zones.get("pending_s")
	if not stored is Dictionary or not SaveFields.is_number(pending):
		return false
	var board: Dictionary = stored
	zone_board = board.duplicate(true)
	zone_pending_s = pending
	return true


## Lee las mejoras de la empresa (HU-31) y el nivel de la sede (HU-49); que tengan sentido lo
## revisan Company y Headquarters.
func _read_company(company: Dictionary) -> bool:
	var upgrades: Variant = company.get("upgrades")
	var hq: Variant = company.get("hq")
	if not upgrades is Dictionary or not SaveFields.is_number(hq):
		return false
	hq_level = int(hq)
	# La sede congelada (HU-44) es opcional: los guardados de antes no la traen.
	var frozen: Variant = company.get("hq_frozen", false)
	if not frozen is bool:
		return false
	hq_frozen = frozen
	var stored: Dictionary = upgrades
	company_upgrades = stored.duplicate()
	return true


## Lee la panadería (HU-32); que el estado tenga sentido lo revisa Business.
func _read_business(business: Dictionary) -> bool:
	var numbers: Dictionary[String, float] = SaveFields.numbers(
		business, ["bakery", "loan_left", "pending_s"]
	)
	if numbers.is_empty():
		return false
	bakery_state = int(numbers["bakery"])
	bakery_loan_left = numbers["loan_left"]
	bakery_pending_s = numbers["pending_s"]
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
	return _read_company_trips(rival.get("companies"))


## Viajes de hoy de cada empresa rival (HU-55); sin dato queda vacío. false si está mal formado.
func _read_company_trips(raw: Variant) -> bool:
	rival_company_trips = PackedInt32Array()
	if raw == null:
		return true
	if not raw is Array:
		return false
	for value: Variant in raw:
		if not SaveFields.is_number(value) or float(value) < 0.0:
			return false
		rival_company_trips.append(int(value))
	return true
