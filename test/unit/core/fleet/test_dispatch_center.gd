extends GdUnitTestSuite
## Pruebas de DispatchCenter (HU-36): prioridad de pedidos, conductor más cercano a tiempo y
## rendimiento con 200 pedidos y 5 conductores.

const SPU: float = 2.0
const NOW: float = 1000.0


## Calle recta de 10 esquinas (0 a 9).
func _graph() -> CityGraph:
	var nodes: Array = []
	var edges: Array = []
	for i: int in 10:
		nodes.append({"id": i, "x": i, "y": 0})
	for i: int in 9:
		edges.append({"from": i, "to": i + 1, "weight": 1.0})
	return CityGraph.from_dict({"nodes": nodes, "edges": edges})


func _order(id: int, origin: int, distance: int, pay: float, expires_in: float) -> Order:
	var order: Order = Order.new(id, origin, mini(origin + distance, 9), distance)
	order.pay = BigNumber.from_float(pay)
	order.time_limit_s = 60.0
	order.created_at = NOW
	order.expires_at = NOW + expires_in
	return order


func test_best_pay_per_block_goes_first() -> void:
	var cheap: Order = _order(1, 2, 4, 40.0, 30.0)
	var rich: Order = _order(2, 3, 2, 40.0, 30.0)
	var nodes: Array[int] = [0]
	var result: Dictionary[int, Order] = DispatchCenter.assign(
		[cheap, rich], nodes, _graph(), NOW, SPU, 0.0
	)
	assert_int(result[0].id).is_equal(2)


func test_urgent_order_wins_a_tie() -> void:
	var calm: Order = _order(1, 2, 2, 20.0, 50.0)
	var urgent: Order = _order(2, 4, 2, 20.0, 5.0)
	assert_float(DispatchCenter.priority(urgent, NOW, 0.01)).is_less(
		DispatchCenter.priority(calm, NOW, 0.01)
	)
	var nodes: Array[int] = [0]
	var result: Dictionary[int, Order] = DispatchCenter.assign(
		[calm, urgent], nodes, _graph(), NOW, SPU, 0.01
	)
	assert_int(result[0].id).is_equal(2)


func test_closest_driver_in_time_gets_the_order() -> void:
	var order: Order = _order(1, 8, 1, 30.0, 30.0)
	var other: Order = _order(2, 1, 1, 10.0, 30.0)
	var nodes: Array[int] = [0, 9]
	var result: Dictionary[int, Order] = DispatchCenter.assign(
		[order, other], nodes, _graph(), NOW, SPU, 0.0
	)
	assert_int(result[1].id).is_equal(1)
	assert_int(result[0].id).is_equal(2)
	assert_int(DispatchCenter.grid_blocks(_graph(), 0, 9)).is_equal(9)


func test_order_out_of_reach_is_skipped() -> void:
	var far: Order = _order(1, 9, 0, 50.0, 30.0)
	far.time_limit_s = 10.0
	var nodes: Array[int] = [0]
	var result: Dictionary[int, Order] = DispatchCenter.assign(
		[far], nodes, _graph(), NOW, SPU, 0.0
	)
	assert_dict(result).is_empty()
	var none: Array[int] = []
	assert_dict(DispatchCenter.assign([far], none, _graph(), NOW, SPU, 0.0)).is_empty()


func test_assigns_200_orders_to_5_drivers_in_under_2_ms() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 36
	var orders: Array[Order] = []
	for i: int in 200:
		orders.append(
			_order(
				i, rng.randi_range(0, 8), rng.randi_range(1, 5), rng.randf_range(10.0, 80.0), 30.0
			)
		)
	var nodes: Array[int] = [0, 2, 4, 6, 8]
	var graph: CityGraph = _graph()
	var runs: int = 20
	var start: int = Time.get_ticks_usec()
	var result: Dictionary[int, Order] = {}
	for run: int in runs:
		result = DispatchCenter.assign(orders, nodes, graph, NOW, SPU, 0.01)
	var average_ms: float = (Time.get_ticks_usec() - start) / 1000.0 / runs
	assert_int(result.size()).is_equal(5)
	assert_float(average_ms).is_less(2.0)
