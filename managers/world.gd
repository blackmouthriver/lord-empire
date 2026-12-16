extends Node
## Datos fijos del mundo: el barrio actual, su grafo, su geometría y sus gasolineras.
##
## No es estado de la partida (eso vive en GameState): se carga de data/ y no cambia.

const CITY_PATH: String = "res://data/maps/barrio_01.json"
const DISTRICTS_PATH: String = "res://data/city/districts.json"
const LANDMARKS_PATH: String = "res://data/city/landmarks.json"

var city_graph: CityGraph
var city_layout: CityLayout
var taxi_start_node: int = 0
## Intersecciones con gasolinera.
var gas_stations: Array[int] = []
## Barrios de la ciudad (HU-34).
var district_map: DistrictMap
## Lugares reconocibles y avenidas con nombre (HU-74).
var landmarks: CityLandmarks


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
	_load_districts()
	_load_landmarks()


## Barrio de una esquina; null si no tiene.
func district_of_node(node_id: int) -> District:
	if district_map == null or not city_graph.has_node(node_id):
		return null
	return district_map.district_at(city_graph.node_grid_position(node_id))


func _load_districts() -> void:
	var data: Dictionary = Config.load_json(DISTRICTS_PATH)
	district_map = DistrictMap.from_dict(data, city_layout.columns, city_layout.rows)
	for error: String in district_map.errors():
		push_error("Barrios %s: %s" % [DISTRICTS_PATH, error])


func _load_landmarks() -> void:
	var data: Dictionary = Config.load_json(LANDMARKS_PATH)
	landmarks = CityLandmarks.from_dict(data, city_layout.columns, city_layout.rows)
	for error: String in landmarks.errors():
		push_error("Lugares %s: %s" % [LANDMARKS_PATH, error])
