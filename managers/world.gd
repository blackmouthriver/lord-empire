extends Node
## Datos fijos del mundo: la ciudad actual (calles reales de OpenStreetMap, HU-74), su grafo,
## sus medidas, gasolineras, barrios y lugares famosos.
##
## No es estado de la partida (eso vive en GameState): se carga de data/ y no cambia.

const CITY_PATH: String = "res://data/maps/cdmx.json"

var city_graph: CityGraph
var city_layout: CityLayout
var taxi_start_node: int = 0
## Intersecciones con gasolinera.
var gas_stations: Array[int] = []
## Barrios de la ciudad (HU-34).
var district_map: DistrictMap
## Lugares famosos y glorietas (HU-74).
var landmarks: CityLandmarks
## Relleno del mapa (HU-74): parques y agua (polígonos) y lotes de edificios decorativos.
var parks: Array[PackedVector2Array] = []
var water: Array[PackedVector2Array] = []
var lot_positions: PackedVector2Array = PackedVector2Array()
var lot_kinds: PackedStringArray = PackedStringArray()


func _ready() -> void:
	load_city(CITY_PATH)


## Carga un barrio desde data/maps/.
func load_city(path: String) -> void:
	var data: Dictionary = Config.load_json(path)
	city_graph = CityGraph.from_dict(data)
	city_layout = CityLayout.from_dict(data)
	taxi_start_node = data.get("taxi_start", 0)
	gas_stations.clear()
	var stations: Array = data.get("gas_stations", [])
	for station: int in stations:
		gas_stations.append(station)
	for error: String in city_graph.errors():
		push_error("Mapa %s: %s" % [path, error])
	district_map = DistrictMap.from_dict(data)
	for error: String in district_map.errors():
		push_error("Barrios %s: %s" % [path, error])
	landmarks = CityLandmarks.from_dict(data)
	for error: String in landmarks.errors():
		push_error("Lugares %s: %s" % [path, error])
	parks = _polygons(data.get("parks", []))
	water = _polygons(data.get("water", []))
	_load_lots(data.get("lots", []))


## Barrio de una esquina; null si no tiene.
func district_of_node(node_id: int) -> District:
	if district_map == null or not city_graph.has_node(node_id):
		return null
	return district_map.district_at(city_graph.node_position(node_id))


static func _polygons(raw: Variant) -> Array[PackedVector2Array]:
	var result: Array[PackedVector2Array] = []
	if not raw is Array:
		return result
	for shape: Variant in raw:
		var points: PackedVector2Array = PackedVector2Array()
		for pair: Variant in shape if shape is Array else []:
			if pair is Array and (pair as Array).size() == 2:
				points.append(Vector2(float(pair[0]), float(pair[1])))
		if points.size() >= 3:
			result.append(points)
	return result


func _load_lots(raw: Variant) -> void:
	lot_positions.clear()
	lot_kinds.clear()
	if not raw is Array:
		return
	for lot: Variant in raw:
		if lot is Array and (lot as Array).size() == 3:
			lot_positions.append(Vector2(float(lot[0]), float(lot[1])))
			lot_kinds.append(str(lot[2]))
