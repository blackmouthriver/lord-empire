class_name DistrictMap
extends RefCounted
## Barrios de la ciudad (HU-34): a qué barrio pertenece cada punto del mapa. Con calles reales
## (HU-74) cada punto es del barrio con el centro más cercano.
##
## Se arma desde la sección "districts" del mapa. errors() dice qué datos están mal.

const NO_DISTRICT: int = -1

var _districts: Array[District] = []
var _errors: Array[String] = []


## Crea el mapa de barrios desde los datos ("districts": [{id, name_key, color, center}]).
static func from_dict(data: Dictionary) -> DistrictMap:
	var result: DistrictMap = DistrictMap.new()
	var seen: Dictionary[String, bool] = {}
	var list: Array = data.get("districts", [])
	for raw: Variant in list:
		var district: District = District.from_dict(raw if raw is Dictionary else {})
		if district == null:
			result._errors.append("barrio con datos inválidos")
		elif seen.has(district.id):
			result._errors.append("barrio repetido: %s" % district.id)
		else:
			seen[district.id] = true
			result._districts.append(district)
	if result._districts.is_empty():
		result._errors.append("sin barrios")
	return result


## Cantidad de barrios.
func size() -> int:
	return _districts.size()


## Barrio número index; null si no existe.
func district(index: int) -> District:
	if index < 0 or index >= _districts.size():
		return null
	return _districts[index]


## Índice del barrio del punto world_position; NO_DISTRICT si no hay barrios.
func index_at(world_position: Vector2) -> int:
	var best: int = NO_DISTRICT
	var best_distance: float = INF
	for i: int in _districts.size():
		var distance: float = _districts[i].center.distance_squared_to(world_position)
		if distance < best_distance:
			best = i
			best_distance = distance
	return best


## Barrio del punto world_position; null si no hay barrios.
func district_at(world_position: Vector2) -> District:
	return district(index_at(world_position))


## Índice del barrio con ese id; NO_DISTRICT si no existe.
func index_of(district_id: String) -> int:
	for i: int in _districts.size():
		if _districts[i].id == district_id:
			return i
	return NO_DISTRICT


## Problemas de los datos: barrios inválidos o repetidos, o ninguno.
func errors() -> Array[String]:
	return _errors.duplicate()
