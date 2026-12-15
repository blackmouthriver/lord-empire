class_name RouteCache
extends RefCounted
## Guarda las rutas ya calculadas para no repetir Dijkstra al simular muchos días seguidos.
## Sirve como router de DriverBrain y DriverAgent.

var _graph: CityGraph
var _routes: Dictionary = {}


func _init(graph: CityGraph) -> void:
	_graph = graph


## Ruta más corta de from_node a to_node (la calcula la primera vez).
func find(from_node: int, to_node: int) -> Route:
	var key: Vector2i = Vector2i(from_node, to_node)
	if not _routes.has(key):
		_routes[key] = Dijkstra.find_route(_graph, from_node, to_node)
	return _routes[key]


## Cuántas rutas hay guardadas.
func size() -> int:
	return _routes.size()


## Olvida las rutas guardadas (por ejemplo, al cambiar el peso de las calles por el clima).
func clear() -> void:
	_routes.clear()
