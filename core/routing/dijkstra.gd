class_name Dijkstra
extends RefCounted
## Ruta más corta en el grafo del barrio con el algoritmo de Dijkstra, hecho a mano.
##
## Usa un MinHeap con borrado perezoso: O((V + E) log V). Respeta las calles de un sentido
## porque solo sigue CityGraph.neighbors(). Las calles con peso INF se tratan como cerradas.


## Busca la ruta más barata de from_id a to_id; Route.not_found() si no hay camino.
static func find_route(graph: CityGraph, from_id: int, to_id: int) -> Route:
	if not graph.has_node(from_id) or not graph.has_node(to_id):
		return Route.not_found()
	var distances: Dictionary = {from_id: 0.0}
	var previous: Dictionary = {}
	var heap: MinHeap = MinHeap.new()
	heap.push(0.0, from_id)
	while not heap.is_empty():
		var distance: float = heap.peek_priority()
		var current: int = heap.pop()
		if current == to_id:
			return Route.new(_build_path(previous, from_id, to_id), distance)
		if distance > distances.get(current, INF):
			continue
		for next_id: int in graph.neighbors(current):
			var candidate: float = distance + graph.edge_weight(current, next_id)
			if candidate < distances.get(next_id, INF):
				distances[next_id] = candidate
				previous[next_id] = current
				heap.push(candidate, next_id)
	return Route.not_found()


static func _build_path(previous: Dictionary, from_id: int, to_id: int) -> Array[int]:
	var path: Array[int] = [to_id]
	var current: int = to_id
	while current != from_id:
		current = previous[current]
		path.push_front(current)
	return path
