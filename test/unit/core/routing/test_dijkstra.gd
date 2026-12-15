extends GdUnitTestSuite
## Pruebas de Dijkstra: ruta conocida, sentido único, sin ruta, cambio de peso y
## comparación contra fuerza bruta en 200 grafos al azar.

const RANDOM_GRAPHS: int = 200
const RANDOM_NODES: int = 6


func _edge(from_id: int, to_id: int, weight: float, one_way: bool = false) -> Dictionary:
	return {"from": from_id, "to": to_id, "weight": weight, "one_way": one_way}


func _graph(node_total: int, edges: Array[Dictionary]) -> CityGraph:
	var nodes: Array[Dictionary] = []
	for i: int in node_total:
		nodes.append({"id": i, "x": i, "y": 0})
	return CityGraph.from_dict({"nodes": nodes, "edges": edges})


## Cuadrado 0-1-2-3 con un atajo caro 0-2.
func _square() -> CityGraph:
	var edges: Array[Dictionary] = [
		_edge(0, 1, 1.0), _edge(1, 2, 1.0), _edge(2, 3, 1.0), _edge(3, 0, 1.0), _edge(0, 2, 5.0)
	]
	return _graph(4, edges)


func test_finds_known_shortest_route() -> void:
	var route: Route = Dijkstra.find_route(_square(), 0, 2)
	assert_bool(route.is_found()).is_true()
	assert_float(route.cost).is_equal(2.0)
	assert_int(route.nodes.size()).is_equal(3)
	assert_int(route.nodes[0]).is_equal(0)
	assert_int(route.nodes[2]).is_equal(2)


func test_route_to_same_node_is_just_that_node() -> void:
	var route: Route = Dijkstra.find_route(_square(), 3, 3)
	assert_bool(route.is_found()).is_true()
	assert_float(route.cost).is_equal(0.0)
	assert_array(route.nodes).contains_exactly([3])


func test_never_goes_against_a_one_way_street() -> void:
	var edges: Array[Dictionary] = [_edge(0, 1, 1.0, true), _edge(1, 2, 1.0), _edge(2, 0, 10.0)]
	var graph: CityGraph = _graph(3, edges)
	var route: Route = Dijkstra.find_route(graph, 1, 0)
	assert_array(route.nodes).contains_exactly([1, 2, 0])
	assert_float(route.cost).is_equal(11.0)


func test_returns_no_route_when_unreachable() -> void:
	var edges: Array[Dictionary] = [_edge(0, 1, 1.0, true)]
	var graph: CityGraph = _graph(3, edges)
	assert_bool(Dijkstra.find_route(graph, 1, 0).is_found()).is_false()
	assert_bool(Dijkstra.find_route(graph, 0, 2).is_found()).is_false()
	assert_array(Dijkstra.find_route(graph, 0, 2).nodes).is_empty()


func test_unknown_nodes_have_no_route() -> void:
	assert_bool(Dijkstra.find_route(_square(), 0, 99).is_found()).is_false()
	assert_bool(Dijkstra.find_route(_square(), 99, 0).is_found()).is_false()


func test_route_changes_when_a_street_gets_heavier() -> void:
	var graph: CityGraph = _square()
	assert_array(Dijkstra.find_route(graph, 0, 1).nodes).contains_exactly([0, 1])
	graph.set_edge_weight(0, 1, 10.0)
	var route: Route = Dijkstra.find_route(graph, 0, 1)
	assert_array(route.nodes).contains_exactly([0, 3, 2, 1])
	assert_float(route.cost).is_equal(3.0)


func test_matches_brute_force_on_random_graphs() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 2027
	for i: int in RANDOM_GRAPHS:
		var graph: CityGraph = _random_graph(rng)
		var from_id: int = rng.randi_range(0, RANDOM_NODES - 1)
		var to_id: int = rng.randi_range(0, RANDOM_NODES - 1)
		var route: Route = Dijkstra.find_route(graph, from_id, to_id)
		var best: float = _brute_force_cost(graph, from_id, to_id, [from_id])
		if is_inf(best):
			assert_bool(route.is_found()).is_false()
		else:
			assert_float(route.cost).is_equal_approx(best, 0.0001)
			assert_float(_path_cost(graph, route.nodes)).is_equal_approx(best, 0.0001)


func _random_graph(rng: RandomNumberGenerator) -> CityGraph:
	var edges: Array[Dictionary] = []
	for a: int in RANDOM_NODES:
		for b: int in range(a + 1, RANDOM_NODES):
			if rng.randf() < 0.45:
				var weight: float = rng.randf_range(0.5, 5.0)
				var one_way: bool = rng.randf() < 0.4
				if one_way and rng.randf() < 0.5:
					edges.append(_edge(b, a, weight, true))
				else:
					edges.append(_edge(a, b, weight, one_way))
	return _graph(RANDOM_NODES, edges)


func _brute_force_cost(graph: CityGraph, current: int, target: int, visited: Array) -> float:
	if current == target:
		return 0.0
	var best: float = INF
	for next_id: int in graph.neighbors(current):
		if visited.has(next_id):
			continue
		var rest: float = _brute_force_cost(graph, next_id, target, visited + [next_id])
		best = minf(best, graph.edge_weight(current, next_id) + rest)
	return best


func _path_cost(graph: CityGraph, nodes: Array[int]) -> float:
	var total: float = 0.0
	for i: int in nodes.size() - 1:
		total += graph.edge_weight(nodes[i], nodes[i + 1])
	return total
