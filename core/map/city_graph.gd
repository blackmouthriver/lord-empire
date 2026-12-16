class_name CityGraph
extends RefCounted
## Grafo dirigido y ponderado de una ciudad: cruces (nodos) con su posición en el mapa y calles
## (aristas) con su forma, clase y nombre.
##
## Se construye desde un Dictionary leído de data/maps/ (calles reales de OpenStreetMap, HU-74).
## Si los datos tienen errores, is_valid() devuelve false y errors() explica cada uno.

const NO_NODE: int = -1

## Píxeles que mide una cuadra (la unidad del juego); 1 en los mapas de prueba en cuadrícula.
var block_px: float = 1.0
var _positions: Dictionary[int, Vector2] = {}
var _adjacency: Dictionary = {}
var _streets: Array[Street] = []
## Calles que tocan cada cruce (para nombrar esquinas).
var _streets_at: Dictionary[int, Array] = {}
var _errors: Array[String] = []
## Peso original de cada calle (mismo orden que _streets), para volver a él tras la lluvia.
var _base_weights: Array[float] = []


## Crea el grafo desde los datos del mapa (claves "nodes" y "edges").
static func from_dict(data: Dictionary) -> CityGraph:
	var graph: CityGraph = CityGraph.new()
	if not data.has("nodes") or not data.has("edges"):
		graph._errors.append("faltan las secciones 'nodes' o 'edges'")
		return graph
	graph.block_px = maxf(float(data.get("block_px", 1.0)), 0.001)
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
	ids.assign(_positions.keys())
	return ids


## true si existe la intersección.
func has_node(node_id: int) -> bool:
	return _positions.has(node_id)


## Posición del cruce en el mapa (píxeles del mundo); Vector2.ZERO si no existe.
func node_position(node_id: int) -> Vector2:
	return _positions.get(node_id, Vector2.ZERO)


## Cruce más cercano a un punto del mapa; NO_NODE si el grafo está vacío.
func nearest_node(world_position: Vector2) -> int:
	var best: int = NO_NODE
	var best_distance: float = INF
	for node_id: int in _positions:
		var distance: float = _positions[node_id].distance_squared_to(world_position)
		if distance < best_distance:
			best = node_id
			best_distance = distance
	return best


## Calle que va de from_id a to_id (en cualquier sentido permitido); null si no hay.
func street_between(from_id: int, to_id: int) -> Street:
	for street: Street in _streets_at.get(from_id, []):
		if _street_joins(street, from_id, to_id):
			return street
	return null


## Nombres distintos de las calles que se cruzan en node_id (sin vacíos), de la más importante
## (avenida) a la menos.
func street_names_at(node_id: int) -> Array[String]:
	var names: Array[String] = []
	var streets: Array = _streets_at.get(node_id, [])
	streets.sort_custom(func(a: Street, b: Street) -> bool: return a.weight < b.weight)
	for street: Street in streets:
		if not street.name.is_empty() and not names.has(street.name):
			names.append(street.name)
	return names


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


## Cuadras que mide el recorrido por los cruces nodes, siguiendo la forma de cada calle
## (redondeado, al menos 1 si hay más de un cruce). Es la distancia del juego para pagos,
## tiempos y gasolina.
func path_blocks(nodes: Array[int]) -> int:
	if nodes.size() < 2:
		return 0
	var total: float = 0.0
	for i: int in range(1, nodes.size()):
		var street: Street = street_between(nodes[i - 1], nodes[i])
		if street != null:
			total += street.length()
		else:
			total += node_position(nodes[i - 1]).distance_to(node_position(nodes[i]))
	return maxi(1, roundi(total / block_px))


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
	_positions[node_id] = Vector2(float(node_data.get("x", 0.0)), float(node_data.get("y", 0.0)))
	_adjacency[node_id] = {}
	_streets_at[node_id] = []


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
	street.kind = str(edge_data.get("kind", ""))
	street.name = str(edge_data.get("name", ""))
	street.points = _points_of(edge_data.get("points", []), from_id, to_id)
	_streets.append(street)
	_streets_at[from_id].append(street)
	_streets_at[to_id].append(street)
	_base_weights.append(weight)
	_set_adjacency(street)


## Forma de la calle desde from_id hasta to_id; si los datos no traen forma, la línea recta.
func _points_of(raw: Variant, from_id: int, to_id: int) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	if raw is Array:
		for pair: Variant in raw:
			if pair is Array and (pair as Array).size() == 2:
				points.append(Vector2(float(pair[0]), float(pair[1])))
	if points.size() < 2:
		points = PackedVector2Array([_positions[from_id], _positions[to_id]])
	return points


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
