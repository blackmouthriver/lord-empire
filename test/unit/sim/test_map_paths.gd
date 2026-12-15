extends GdUnitTestSuite
## Pruebas de MapPaths: posiciones de las intersecciones y recorrido para dibujar.


func _graph() -> CityGraph:
	return World.city_graph


func _layout() -> CityLayout:
	return World.city_layout


func test_node_position_matches_layout() -> void:
	var expected: Vector2 = _layout().grid_to_world(_graph().node_grid_position(5))
	assert_vector(MapPaths.node_position(_graph(), _layout(), 5)).is_equal(expected)


func test_walker_follows_path() -> void:
	var path: Array[int] = [0, 1, 2]
	var walker: RouteWalker = MapPaths.build_walker(_graph(), _layout(), path)
	assert_vector(walker.position_at(0.0)).is_equal(MapPaths.node_position(_graph(), _layout(), 0))
	var end: Vector2 = MapPaths.node_position(_graph(), _layout(), 2)
	assert_vector(walker.position_at(walker.total_cost())).is_equal(end)
