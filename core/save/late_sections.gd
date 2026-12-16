class_name LateSections
extends RefCounted
## Secciones opcionales del guardado que llegaron al final de la fase 3: familia (HU-41),
## trampas de Salgado (HU-42), garaje de colección (HU-45) y calificación del servicio (HU-58);
## y en la fase 4, el prestigio (HU-62).
## Los guardados de antes no las traen y empiezan de cero. Separado de ProgressionSnapshot
## para que no pase de 400 líneas.

## Familia: último día de visita a doña Rosa y segundos que le quedan a su bono.
var rosa_last_visit_day: int = -1
var rosa_bonus_left_s: float = 0.0
## Garaje de colección: carros, colecciones premiadas y retos cumplidos.
var collection_cars: Array[String] = []
var collection_sets: Array[String] = []
var collection_challenges: int = 0
## Trampas de Salgado: la que viene (o null) y negocios cerrados (id -> días).
var rival_trick: RivalTrick = null
var closed_shops: Dictionary = {}
## Calificación del servicio: estrellas sumadas y viajes calificados.
var service_stars: int = 0
var service_count: int = 0
## Prestigio: Influencia, ciudades vendidas y delegadas, e ingreso por minuto de las delegadas.
var influence: int = 0
var cities_sold: int = 0
var cities_delegated: int = 0
var delegated_income: float = 0.0
## Bonos de Influencia (HU-63): id -> nivel.
var prestige_bonuses: Dictionary = {}
## Lingotes (HU-64): horas offline compradas, pinturas compradas y la elegida.
var gold_offline_hours: int = 0
var owned_paints: Array[String] = []
var taxi_paint: String = ""


## Agrega sus secciones al diccionario del guardado.
func write(into: Dictionary) -> void:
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
	into["service"] = {"stars": service_stars, "count": service_count}
	into["gold"] = {
		"offline_hours": gold_offline_hours,
		"paints": Array(owned_paints),
		"paint": taxi_paint,
	}
	into["prestige"] = {
		"influence": influence,
		"sold": cities_sold,
		"delegated": cities_delegated,
		"income": delegated_income,
		"bonuses": prestige_bonuses.duplicate(),
	}


## Lee sus secciones; false si alguna está mal formada.
func read(data: Dictionary) -> bool:
	return (
		_read_family(data.get("family"))
		and _read_tricks(data.get("tricks"))
		and _read_collection(data.get("collection"))
		and _read_service(data.get("service"))
		and _read_prestige(data.get("prestige"))
		and _read_gold(data.get("gold"))
	)


## Lee los usos de los lingotes (HU-64); los guardados de antes no los traen.
func _read_gold(raw: Variant) -> bool:
	if raw == null:
		return true
	if not raw is Dictionary:
		return false
	var hours: Variant = raw.get("offline_hours")
	var paints: Variant = raw.get("paints")
	var paint: Variant = raw.get("paint")
	if not (hours is int or hours is float) or not paints is Array or not paint is String:
		return false
	gold_offline_hours = maxi(int(hours), 0)
	owned_paints.clear()
	for id: Variant in paints:
		if id is String:
			owned_paints.append(id)
	taxi_paint = paint
	return true


## Lee el prestigio (HU-62); los guardados de antes no lo traen.
func _read_prestige(raw: Variant) -> bool:
	if raw == null:
		return true
	if not raw is Dictionary:
		return false
	var numbers: Dictionary[String, float] = SaveFields.numbers(
		raw as Dictionary, ["influence", "sold", "delegated", "income"]
	)
	if numbers.is_empty():
		return false
	influence = maxi(int(numbers["influence"]), 0)
	cities_sold = maxi(int(numbers["sold"]), 0)
	cities_delegated = maxi(int(numbers["delegated"]), 0)
	delegated_income = maxf(numbers["income"], 0.0)
	return _read_bonuses((raw as Dictionary).get("bonuses", {}))


## Bonos de Influencia (HU-63): id -> nivel entero; los guardados de la HU-62 no los traen.
func _read_bonuses(raw: Variant) -> bool:
	if not raw is Dictionary:
		return false
	prestige_bonuses = {}
	for key: Variant in raw:
		var value: Variant = raw[key]
		if not key is String or not (value is int or value is float):
			return false
		prestige_bonuses[key] = int(value)
	return true


## Lee la calificación del servicio (HU-58).
func _read_service(raw: Variant) -> bool:
	if raw == null:
		return true
	if not raw is Dictionary:
		return false
	var numbers: Dictionary[String, float] = SaveFields.numbers(
		raw as Dictionary, ["stars", "count"]
	)
	if numbers.is_empty():
		return false
	service_count = maxi(int(numbers["count"]), 0)
	service_stars = clampi(int(numbers["stars"]), 0, service_count * ServiceRating.MAX_STARS)
	return true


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
