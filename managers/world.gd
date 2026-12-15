extends Node
## Datos fijos del mundo: el barrio actual, su grafo, su geometría y sus gasolineras.
##
## No es estado de la partida (eso vive en GameState): se carga de data/ y no cambia.

const CITY_PATH: String = "res://data/maps/barrio_01.json"

var city_graph: CityGraph
var city_layout: CityLayout
var taxi_start_node: int = 0
## Intersecciones con gasolinera.
var gas_stations: Array[int] = []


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
