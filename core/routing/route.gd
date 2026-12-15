class_name Route
extends RefCounted
## Resultado de buscar una ruta: intersecciones en orden y su costo total.
##
## Si no hay camino posible ("sin ruta"), nodes está vacío y cost es INF.

var nodes: Array[int] = []
var cost: float = INF


func _init(p_nodes: Array[int] = [], p_cost: float = INF) -> void:
	nodes = p_nodes
	cost = p_cost


## Ruta vacía que significa "sin ruta".
static func not_found() -> Route:
	return Route.new()


## true si existe un camino.
func is_found() -> bool:
	return not nodes.is_empty()
