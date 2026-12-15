class_name CityGraph
extends RefCounted
## Grafo dirigido y ponderado de un barrio: intersecciones (nodos) y calles (aristas).
##
## Se construye desde un Dictionary leído de data/maps/. Si los datos tienen errores,
## is_valid() devuelve false y errors() explica cada uno.

const NO_POSITION: Vector2i = Vector2i(-1, -1)
const NO_NODE: int = -1

var _positions: Dictionary = {}
var _adjacency: Dictionary = {}
var _by_position: Dictionary = {}
var _streets: Array[Street] = []
var _errors: Array[String] = []
## Peso original de cada calle (mismo orden que _streets), para volver a él tras la lluvia.
var _base_weights: Array[float] = []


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


## Intersección en (columna, fila); NO_NODE si no hay.
func node_at(cell: Vector2i) -> int:
	return _by_position.get(cell, NO_NODE)


## Cambia el peso de una calle existente (en ambos sentidos si es de doble sentido).
## Sirve para lluvia, tráfico u obras. No crea calles nuevas.
func set_edge_weight(from_id: int, to_id: int, weight: float) -> void:
	for street: Street in _streets:
		if _street_joins(street, from_id, to_id):
			street.weight = weight
			_set_adjacency(street)
			return


## Intersecciones a las que se puede ir directamente desde node_id, respetando el sentido.
func neighbors(node_id: int) -> Array[int]:
	var result: Array[int] = []
	if not _adjacency.has(node_id):
		return result
	var targets: Dictionary = _adjacency[node_id]
	for target: int in targets:
		result.append(target)
	return result


## Pone a cada calle su peso original por factor_for.call(calle) (Callable(Street) -> float),
## por ejemplo lluvia o hora pico (HU-24). Con factor 1 la calle vuelve a su peso original.
func apply_street_factors(factor_for: Callable) -> void:
	for i: int in _streets.size():
		var street: Street = _streets[i]
		var factor: float = factor_for.call(street)
		street.weight = _base_weights[i] * maxf(factor, 0.01)
		_set_adjacency(street)


## Peso original de la calle de from_id a to_id; INF si no existe.
func base_weight(from_id: int, to_id: int) -> float:
	for i: int in _streets.size():
		if _street_joins(_streets[i], from_id, to_id):
			return _base_weights[i]
	return INF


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
	_by_position[Vector2i(x, y)] = node_id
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
	var street: Street = Street.new(from_id, to_id, weight, one_way)
	_streets.append(street)
	_base_weights.append(weight)
	_set_adjacency(street)


func _street_joins(street: Street, from_id: int, to_id: int) -> bool:
	if street.from_id == from_id and street.to_id == to_id:
		return true
	return not street.one_way and street.from_id == to_id and street.to_id == from_id


func _set_adjacency(street: Street) -> void:
	var forward: Dictionary = _adjacency[street.from_id]
	forward[street.to_id] = street.weight
	if not street.one_way:
		var backward: Dictionary = _adjacency[street.to_id]
		backward[street.from_id] = street.weight
