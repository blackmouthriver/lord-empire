extends GdUnitTestSuite
## Pruebas de DriverPick: costo, cuadras y recorrido completo.


## Cruces en línea, a una cuadra uno del otro.
func _graph() -> CityGraph:
	var nodes: Array = []
	var edges: Array = []
	for i: int in 6:
		nodes.append({"id": i, "x": i, "y": 0})
	for i: int in 5:
		edges.append({"from": i, "to": i + 1, "weight": 1.0})
	return CityGraph.from_dict({"nodes": nodes, "edges": edges})


func _pick() -> DriverPick:
	var order: Order = Order.new(1, 3, 5, 2)
	var pickup: Route = Route.new([1, 2, 3] as Array[int], 1.6)
	var trip: Route = Route.new([3, 4, 5] as Array[int], 2.0)
	return DriverPick.new(order, pickup, trip, 1.0)


func test_total_cost() -> void:
	assert_float(_pick().total_cost()).is_equal_approx(3.6, 0.0001)


func test_total_blocks() -> void:
	assert_int(_pick().total_blocks(_graph())).is_equal(4)


func test_path_does_not_repeat_origin() -> void:
	assert_array(_pick().path()).contains_exactly([1, 2, 3, 4, 5])


func test_pickup_at_same_corner() -> void:
	var order: Order = Order.new(1, 3, 4, 1)
	var pick: DriverPick = DriverPick.new(
		order, Route.new([3] as Array[int], 0.0), Route.new([3, 4] as Array[int], 1.0), 1.0
	)
	assert_int(pick.total_blocks(_graph())).is_equal(1)
	assert_array(pick.path()).contains_exactly([3, 4])
