extends GdUnitTestSuite
## Pruebas de MapPaths: posiciones de los cruces y recorrido por la forma de las calles.


func _graph() -> CityGraph:
	return (
		CityGraph
		. from_dict(
			{
				"nodes":
				[
					{"id": 0, "x": 0, "y": 0},
					{"id": 1, "x": 100, "y": 0},
					{"id": 2, "x": 100, "y": 100}
				],
				"edges":
				[
					{"from": 0, "to": 1, "weight": 1.0, "points": [[0, 0], [50, -50], [100, 0]]},
					{"from": 1, "to": 2, "weight": 2.0},
				],
			}
		)
	)


func test_node_position_comes_from_the_graph() -> void:
	assert_vector(MapPaths.node_position(_graph(), 2)).is_equal(Vector2(100, 100))


func test_walker_follows_the_street_shape_and_keeps_its_cost() -> void:
	var path: Array[int] = [0, 1, 2]
	var walker: RouteWalker = MapPaths.build_walker(_graph(), path)
	assert_float(walker.total_cost()).is_equal_approx(3.0, 0.0001)
	assert_vector(walker.position_at(0.5)).is_equal_approx(Vector2(50, -50), Vector2(0.01, 0.01))
	assert_vector(walker.position_at(walker.total_cost())).is_equal(Vector2(100, 100))


func test_walker_goes_backwards_along_a_two_way_street() -> void:
	var path: Array[int] = [1, 0]
	var walker: RouteWalker = MapPaths.build_walker(_graph(), path)
	assert_vector(walker.position_at(0.5)).is_equal_approx(Vector2(50, -50), Vector2(0.01, 0.01))
