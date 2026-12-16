extends GdUnitTestSuite
## Pruebas de OrderGenerator: pedidos con semilla fija, origen y destino distintos y conectados.

const SAMPLES: int = 300


func _rules() -> OrderRules:
	return (
		OrderRules
		. from_dict(
			{
				"base_pay": 20,
				"pay_per_unit": 8,
				"spawn_interval_s": 8,
				"max_visible": 4,
				"expire_s": 30,
				"time_limit_base_s": 10,
				"time_limit_per_unit_s": 2.5,
			}
		)
	)


func _edge(from_id: int, to_id: int, one_way: bool) -> Dictionary:
	return {"from": from_id, "to": to_id, "weight": 1.0, "one_way": one_way}


## Línea 0-1-2 de doble sentido, 3 solo recibe (3 no tiene salida) y 4 está aislado.
func _graph() -> CityGraph:
	var nodes: Array[Dictionary] = []
	for i: int in 5:
		nodes.append({"id": i, "x": i, "y": 0})
	var edges: Array[Dictionary] = [_edge(0, 1, false), _edge(1, 2, false), _edge(2, 3, true)]
	return CityGraph.from_dict({"nodes": nodes, "edges": edges})


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func test_order_has_all_fields() -> void:
	var generator: OrderGenerator = OrderGenerator.new(_graph(), _rules(), _rng(7))
	var order: Order = generator.generate(7, 100.0)
	assert_object(order).is_not_null()
	assert_int(order.id).is_equal(7)
	assert_int(order.distance).is_greater(0)
	assert_float(order.pay.to_float()).is_equal_approx(20.0 + 8.0 * order.distance, 0.0001)
	assert_float(order.time_limit_s).is_equal(10.0 + 2.5 * order.distance)
	assert_float(order.created_at).is_equal(100.0)
	assert_float(order.expires_at).is_equal(130.0)


func test_origin_and_destination_are_distinct_and_connected() -> void:
	var graph: CityGraph = _graph()
	var generator: OrderGenerator = OrderGenerator.new(graph, _rules(), _rng(11))
	for i: int in SAMPLES:
		var order: Order = generator.generate(i, 0.0)
		assert_int(order.origin).is_not_equal(order.destination)
		var route: Route = Dijkstra.find_route(graph, order.origin, order.destination)
		assert_bool(route.is_found()).is_true()
		assert_int(order.distance).is_equal(route.nodes.size() - 1)
		assert_int(order.origin).is_not_equal(3)
		assert_int(order.origin).is_not_equal(4)


func test_same_seed_gives_same_orders() -> void:
	var first: OrderGenerator = OrderGenerator.new(_graph(), _rules(), _rng(99))
	var second: OrderGenerator = OrderGenerator.new(_graph(), _rules(), _rng(99))
	for i: int in 20:
		var a: Order = first.generate(i, 0.0)
		var b: Order = second.generate(i, 0.0)
		assert_int(a.origin).is_equal(b.origin)
		assert_int(a.destination).is_equal(b.destination)


func test_graph_without_routes_gives_no_order() -> void:
	var nodes: Array[Dictionary] = [{"id": 0, "x": 0, "y": 0}, {"id": 1, "x": 1, "y": 0}]
	var graph: CityGraph = CityGraph.from_dict({"nodes": nodes, "edges": []})
	var generator: OrderGenerator = OrderGenerator.new(graph, _rules(), _rng(1))
	assert_object(generator.generate(1, 0.0)).is_null()


func test_orders_start_near_the_focus_and_stay_short() -> void:
	var rules: OrderRules = _rules()
	rules.spawn_radius_blocks = 1.0
	rules.max_trip_blocks = 1.0
	var generator: OrderGenerator = OrderGenerator.new(_graph(), rules, _rng(7))
	generator.focus = 0
	for i: int in SAMPLES:
		var order: Order = generator.generate(i, 0.0)
		assert_array([0, 1]).contains([order.origin])
		assert_int(absi(order.destination - order.origin)).is_equal(1)
		assert_int(order.distance).is_equal(1)


func test_rules_read_spawn_radius_and_trip_cap() -> void:
	var rules: OrderRules = OrderRules.from_dict({"spawn_radius_blocks": 8, "max_trip_blocks": 12})
	assert_float(rules.spawn_radius_blocks).is_equal(8.0)
	assert_float(rules.max_trip_blocks).is_equal(12.0)
