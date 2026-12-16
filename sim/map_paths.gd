class_name MapPaths
extends RefCounted
## Pasa rutas del grafo a puntos del mapa para dibujar taxis que se mueven (el del jugador, los
## conductores y los rivales). Con calles reales (HU-74) el taxi sigue la forma de cada calle.


## Punto del mapa de un cruce.
static func node_position(graph: CityGraph, node_id: int) -> Vector2:
	return graph.node_position(node_id)


## Recorrido que sigue path (lista de cruces) por la forma de cada calle. El costo de cada calle
## se reparte entre sus tramos según su largo.
static func build_walker(graph: CityGraph, path: Array[int]) -> RouteWalker:
	var points: PackedVector2Array = PackedVector2Array()
	var costs: Array[float] = []
	if path.is_empty():
		return RouteWalker.new(points, costs)
	points.append(graph.node_position(path[0]))
	for i: int in range(1, path.size()):
		var cost: float = graph.edge_weight(path[i - 1], path[i])
		var street: Street = graph.street_between(path[i - 1], path[i])
		var shape: PackedVector2Array = PackedVector2Array([points[points.size() - 1]])
		if street != null:
			shape = street.points_from(path[i - 1])
		else:
			shape.append(graph.node_position(path[i]))
		_append_shape(points, costs, shape, cost)
	return RouteWalker.new(points, costs)


## Agrega los puntos de shape (sin el primero, que ya está) con su parte del costo.
static func _append_shape(
	points: PackedVector2Array, costs: Array[float], shape: PackedVector2Array, cost: float
) -> void:
	var total: float = 0.0
	for j: int in range(1, shape.size()):
		total += shape[j - 1].distance_to(shape[j])
	for j: int in range(1, shape.size()):
		var piece: float = shape[j - 1].distance_to(shape[j])
		var share: float = cost / (shape.size() - 1) if total <= 0.0 else cost * piece / total
		points.append(shape[j])
		costs.append(maxf(share, 0.0001))
