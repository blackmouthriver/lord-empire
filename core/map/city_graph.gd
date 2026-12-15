class_name CityGraph
extends RefCounted
## Grafo dirigido y ponderado de un barrio: intersecciones (nodos) y calles (aristas).
##
## Se construye desde un Dictionary leído de data/maps/. Si los datos tienen errores,
## is_valid() devuelve false y errors() explica cada uno.

const NO_POSITION: Vector2i = Vector2i(-1, -1)

var _positions: Dictionary = {}
var _adjacency: Dictionary = {}
var _streets: Array[Street] = []
var _errors: Array[String] = []


## Crea el grafo desde los datos del mapa (claves "nodes" y "edges").
static func from_dict(data: Dictionary) -> CityGraph:
	var graph: CityGraph = CityGraph.new()
	if not data.has("nodes") or not data.has("edges"):
		graph._errors.append("faltan las secciones 'nodes' o 'edges'")
		return graph
	var nodes: Array = data["nodes"]
	var edges: Array = data["edges"]
	for node_data: Dictionary in nodes:
		graph._add_node(node_data)
	for edge_data: Dictionary in edges:
		graph._add_street(edge_data)
	return graph


## true si los datos se cargaron sin errores.
func is_valid() -> bool:
	return _errors.is_empty()


## Lista de errores encontrados al cargar.
func errors() -> Array[String]:
	return _errors.duplicate()


## Cantidad de intersecciones.
func node_count() -> int:
	return _positions.size()


## Identificadores de todas las intersecciones, en el orden de los datos.
func node_ids() -> Array[int]:
	var ids: Array[int] = []
	for node_id: int in _positions:
		ids.append(node_id)
	return ids


## true si existe la intersección.
func has_node(node_id: int) -> bool:
	return _positions.has(node_id)


## Posición en la cuadrícula (columna, fila); NO_POSITION si no existe.
func node_grid_position(node_id: int) -> Vector2i:
	return _positions.get(node_id, NO_POSITION)


## Intersecciones a las que se puede ir directamente desde node_id, respetando el sentido.
func neighbors(node_id: int) -> Array[int]:
	var result: Array[int] = []
	if not _adjacency.has(node_id):
		return result
	var targets: Dictionary = _adjacency[node_id]
	for target: int in targets:
		result.append(target)
	return result


## Peso de ir de from_id a to_id; INF si no hay calle en ese sentido.
func edge_weight(from_id: int, to_id: int) -> float:
	if not _adjacency.has(from_id):
		return INF
	var targets: Dictionary = _adjacency[from_id]
	return targets.get(to_id, INF)


## Todas las calles, una vez cada una, con su sentido.
func streets() -> Array[Street]:
	return _streets.duplicate()


## Cantidad de calles (una calle de doble sentido cuenta una vez).
func street_count() -> int:
	return _streets.size()


func _add_node(node_data: Dictionary) -> void:
	var node_id: int = node_data.get("id", -1)
	if _positions.has(node_id):
		_errors.append("nodo repetido: %d" % node_id)
		return
	var x: int = node_data.get("x", 0)
	var y: int = node_data.get("y", 0)
	_positions[node_id] = Vector2i(x, y)
	_adjacency[node_id] = {}


func _add_street(edge_data: Dictionary) -> void:
	var from_id: int = edge_data.get("from", -1)
	var to_id: int = edge_data.get("to", -1)
	var weight: float = edge_data.get("weight", 0.0)
	var one_way: bool = edge_data.get("one_way", false)
	if not has_node(from_id) or not has_node(to_id):
		_errors.append("calle con nodo desconocido: %d -> %d" % [from_id, to_id])
		return
	if weight <= 0.0:
		_errors.append("calle con peso no positivo: %d -> %d" % [from_id, to_id])
		return
	_streets.append(Street.new(from_id, to_id, weight, one_way))
	var forward: Dictionary = _adjacency[from_id]
	forward[to_id] = weight
	if not one_way:
		var backward: Dictionary = _adjacency[to_id]
		backward[from_id] = weight
