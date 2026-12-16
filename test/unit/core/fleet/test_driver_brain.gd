extends GdUnitTestSuite
## Pruebas de DriverBrain con casos fijos: pago, distancia y gasolina.

## Gasolina por cuadra en dinero (0.12 L × $4).
const FUEL_PER_BLOCK: float = 0.48


## Calle recta de 6 esquinas (0 a 5), doble sentido, más una esquina 6 aislada.
func _graph() -> CityGraph:
	var nodes: Array = []
	var edges: Array = []
	for i: int in 7:
		nodes.append({"id": i, "x": i, "y": 0})
	for i: int in 5:
		edges.append({"from": i, "to": i + 1, "weight": 1.0})
	return CityGraph.from_dict({"nodes": nodes, "edges": edges})


func _order(id: int, origin: int, destination: int, pay: float) -> Order:
	var order: Order = Order.new(id, origin, destination, absi(destination - origin))
	order.pay = BigNumber.from_float(pay)
	order.time_limit_s = 60.0
	return order


func test_prefers_more_money_per_block() -> void:
	# Desde 0: el 1 paga 40 por 4 cuadras (10/cuadra); el 2 paga 30 por 2 (15/cuadra).
	var far: Order = _order(1, 0, 4, 40.0)
	var near: Order = _order(2, 1, 2, 30.0)
	var pick: DriverPick = DriverBrain.choose([far, near], 0, _graph(), FUEL_PER_BLOCK)
	assert_int(pick.order.id).is_equal(2)


func test_far_pickup_lowers_the_score() -> void:
	# Mismo pago y viaje, pero el 1 está lejos del conductor.
	var far_pickup: Order = _order(1, 5, 4, 30.0)
	var close_pickup: Order = _order(2, 1, 2, 30.0)
	var pick: DriverPick = DriverBrain.choose([far_pickup, close_pickup], 0, _graph(), 0.0)
	assert_int(pick.order.id).is_equal(2)


func test_skips_orders_that_lose_money_on_fuel() -> void:
	var bad: Order = _order(1, 0, 5, 1.0)
	assert_object(DriverBrain.choose([bad], 0, _graph(), FUEL_PER_BLOCK)).is_null()


func test_skips_unreachable_orders() -> void:
	var unreachable: Order = _order(1, 6, 2, 500.0)
	var ok: Order = _order(2, 1, 3, 20.0)
	var pick: DriverPick = DriverBrain.choose([unreachable, ok], 0, _graph(), FUEL_PER_BLOCK)
	assert_int(pick.order.id).is_equal(2)
	assert_object(DriverBrain.evaluate(unreachable, 0, _graph(), FUEL_PER_BLOCK)).is_null()


func test_tie_goes_to_older_order() -> void:
	var newer: Order = _order(5, 1, 2, 30.0)
	var older: Order = _order(3, 1, 2, 30.0)
	var pick: DriverPick = DriverBrain.choose([newer, older], 0, _graph(), FUEL_PER_BLOCK)
	assert_int(pick.order.id).is_equal(3)


func test_no_orders_gives_null() -> void:
	assert_object(DriverBrain.choose([], 0, _graph(), FUEL_PER_BLOCK)).is_null()


func test_evaluate_score_is_net_per_cost() -> void:
	# 2 cuadras a recoger + 2 de viaje = 4; neto 40 - 4 × 0.48 = 38.08.
	var pick: DriverPick = DriverBrain.evaluate(_order(1, 2, 4, 40.0), 0, _graph(), FUEL_PER_BLOCK)
	assert_float(pick.score).is_equal_approx(38.08 / 4.0, 0.0001)
	assert_int(pick.total_blocks(_graph())).is_equal(4)
	assert_float(pick.total_cost()).is_equal(4.0)
	assert_array(pick.path()).contains_exactly([0, 1, 2, 3, 4])


func test_router_replaces_dijkstra() -> void:
	var calls: Array[int] = [0]
	var router: Callable = func(from_node: int, to_node: int) -> Route:
		calls[0] += 1
		return Dijkstra.find_route(_graph(), from_node, to_node)
	var pick: DriverPick = DriverBrain.choose(
		[_order(1, 1, 2, 30.0)], 0, _graph(), FUEL_PER_BLOCK, router
	)
	assert_int(pick.order.id).is_equal(1)
	assert_int(calls[0]).is_equal(2)
