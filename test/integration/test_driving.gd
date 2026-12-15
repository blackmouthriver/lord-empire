extends GdUnitTestSuite
## Integración: el gestor Driving calcula la ruta, mueve el taxi y avisa por el EventBus.

var _routes: Array[PackedVector2Array] = []
var _arrivals: Array[int] = []
var _no_route: Array[int] = []


func before_test() -> void:
	Driving.set_process(false)
	Economy.start()
	Driving.place_taxi(World.taxi_start_node)
	_routes.clear()
	_arrivals.clear()
	_no_route.clear()
	EventBus.taxi_route_changed.connect(_on_route)
	EventBus.taxi_arrived.connect(_on_arrived)
	EventBus.route_not_found.connect(_on_no_route)


func after_test() -> void:
	EventBus.taxi_route_changed.disconnect(_on_route)
	EventBus.taxi_arrived.disconnect(_on_arrived)
	EventBus.route_not_found.disconnect(_on_no_route)
	World.load_city(World.CITY_PATH)
	Driving.place_taxi(World.taxi_start_node)
	Economy.start()
	Driving.set_process(true)


func test_drive_publishes_route_and_arrives() -> void:
	var start: int = World.taxi_start_node
	var target: int = World.city_graph.neighbors(start)[0]
	assert_bool(Driving.request_drive_to(target)).is_true()
	assert_bool(Driving.is_driving()).is_true()
	assert_int(_routes.size()).is_equal(1)
	assert_int(_routes[0].size()).is_equal(2)
	_advance_until_stopped()
	assert_array(_arrivals).contains_exactly([target])
	assert_int(GameState.taxi_node).is_equal(target)
	assert_that(Driving.taxi_position()).is_equal(_world_of(target))
	# Al llegar, la ruta dibujada se borra.
	var last_route: PackedVector2Array = _routes.back()
	assert_int(last_route.size()).is_equal(0)


func test_travel_time_follows_seconds_per_block() -> void:
	var start: int = World.taxi_start_node
	var target: int = World.city_graph.neighbors(start)[0]
	var expected: float = (
		World.city_graph.edge_weight(start, target) * Config.get_float("taxi", "seconds_per_unit")
	)
	Driving.request_drive_to(target)
	Driving.advance(expected * 0.5)
	assert_bool(Driving.is_driving()).is_true()
	Driving.advance(expected * 0.5 + 0.001)
	assert_bool(Driving.is_driving()).is_false()


func test_unreachable_target_reports_no_route() -> void:
	var start: int = World.taxi_start_node
	var target: int = World.city_graph.neighbors(start)[0]
	# Bloquea todas las calles: ningún destino es alcanzable.
	Driving.place_taxi(target)
	for street: Street in World.city_graph.streets():
		World.city_graph.set_edge_weight(street.from_id, street.to_id, INF)
	assert_bool(Driving.request_drive_to(start)).is_false()
	assert_array(_no_route).contains_exactly([start])
	assert_bool(Driving.is_driving()).is_false()


func test_new_target_while_driving_reroutes_without_jumping() -> void:
	var start: int = World.taxi_start_node
	var first: int = World.city_graph.neighbors(start)[0]
	Driving.request_drive_to(first)
	Driving.advance(0.3)
	var position_before: Vector2 = Driving.taxi_position()
	assert_bool(Driving.request_drive_to(start)).is_true()
	var new_route: PackedVector2Array = _routes.back()
	assert_that(new_route[0]).is_equal(position_before)
	assert_that(Driving.taxi_position()).is_equal(position_before)
	_advance_until_stopped()
	assert_int(GameState.taxi_node).is_equal(start)


func _advance_until_stopped() -> void:
	for i: int in 1000:
		if not Driving.is_driving():
			return
		Driving.advance(0.1)


func _world_of(node_id: int) -> Vector2:
	return World.city_layout.grid_to_world(World.city_graph.node_grid_position(node_id))


func _on_route(points: PackedVector2Array) -> void:
	_routes.append(points)


func _on_arrived(node_id: int) -> void:
	_arrivals.append(node_id)


func _on_no_route(node_id: int) -> void:
	_no_route.append(node_id)
