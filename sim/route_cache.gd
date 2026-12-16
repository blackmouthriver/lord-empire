class_name RouteCache
extends RefCounted
## Guarda las rutas ya calculadas para no repetir Dijkstra al simular muchos días seguidos.
## Sirve como router de DriverBrain y DriverAgent.
##
## La primera vez que se sale de un cruce calcula de una vez el árbol de caminos más cortos a
## todos los demás (Dijkstra completo); las siguientes rutas desde ahí solo se leen del árbol.
## En el mapa real (cientos de cruces) esto hace la simulación muchas veces más rápida.

var _graph: CityGraph
var _routes: Dictionary = {}
## Origen -> [anterior por índice (PackedInt32Array), costo por índice (PackedFloat64Array)].
var _trees: Dictionary[int, Array] = {}
var _index: Dictionary[int, int] = {}
var _ids: Array[int] = []
## Vecinos y pesos por índice, copiados del grafo para que Dijkstra no pregunte calle por calle.
var _next: Array[PackedInt32Array] = []
var _weights: Array[PackedFloat64Array] = []


func _init(graph: CityGraph) -> void:
	_graph = graph
	_ids = graph.node_ids()
	for i: int in _ids.size():
		_index[_ids[i]] = i
	_copy_edges()


## Ruta más corta de from_node a to_node (la calcula la primera vez).
func find(from_node: int, to_node: int) -> Route:
	var key: Vector2i = Vector2i(from_node, to_node)
	if not _routes.has(key):
		_routes[key] = _from_tree(from_node, to_node)
	return _routes[key]


## Cuántas rutas hay guardadas.
func size() -> int:
	return _routes.size()


## Olvida las rutas guardadas (por ejemplo, al cambiar el peso de las calles por el clima).
func clear() -> void:
	_routes.clear()
	_trees.clear()
	_copy_edges()


func _copy_edges() -> void:
	_next.clear()
	_weights.clear()
	for id: int in _ids:
		var targets: PackedInt32Array = PackedInt32Array()
		var weights: PackedFloat64Array = PackedFloat64Array()
		for next_id: int in _graph.neighbors(id):
			var weight: float = _graph.edge_weight(id, next_id)
			if not is_inf(weight):
				targets.append(_index[next_id])
				weights.append(weight)
		_next.append(targets)
		_weights.append(weights)


func _from_tree(from_node: int, to_node: int) -> Route:
	if not _index.has(from_node) or not _index.has(to_node):
		return Route.not_found()
	if not _trees.has(from_node):
		_trees[from_node] = _build_tree(from_node)
	var previous: PackedInt32Array = _trees[from_node][0]
	var costs: PackedFloat64Array = _trees[from_node][1]
	var target: int = _index[to_node]
	if is_inf(costs[target]):
		return Route.not_found()
	var path: Array[int] = [to_node]
	var current: int = target
	while _ids[current] != from_node:
		current = previous[current]
		path.push_front(_ids[current])
	return Route.new(path, costs[target])


func _build_tree(from_node: int) -> Array:
	var previous: PackedInt32Array = PackedInt32Array()
	previous.resize(_ids.size())
	previous.fill(-1)
	var costs: PackedFloat64Array = PackedFloat64Array()
	costs.resize(_ids.size())
	costs.fill(INF)
	costs[_index[from_node]] = 0.0
	var heap: MinHeap = MinHeap.new()
	heap.push(0.0, _index[from_node])
	while not heap.is_empty():
		var cost: float = heap.peek_priority()
		var current: int = heap.pop()
		if cost > costs[current]:
			continue
		var targets: PackedInt32Array = _next[current]
		var weights: PackedFloat64Array = _weights[current]
		for k: int in targets.size():
			var candidate: float = cost + weights[k]
			var next: int = targets[k]
			if candidate < costs[next]:
				costs[next] = candidate
				previous[next] = current
				heap.push(candidate, next)
	return [previous, costs]
