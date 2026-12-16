extends GdUnitTestSuite
## Pruebas de RouteWalker: posición del taxi a lo largo de la ruta según el avance.


## Ruta en L: (0,0) -> (100,0) cuesta 1; (100,0) -> (100,100) cuesta 2.
func _walker() -> RouteWalker:
	var points: PackedVector2Array = [Vector2(0, 0), Vector2(100, 0), Vector2(100, 100)]
	return RouteWalker.new(points, [1.0, 2.0])


func test_total_cost_is_sum_of_segments() -> void:
	assert_float(_walker().total_cost()).is_equal(3.0)


func test_position_moves_smoothly_along_segments() -> void:
	var walker: RouteWalker = _walker()
	assert_that(walker.position_at(0.0)).is_equal(Vector2(0, 0))
	assert_that(walker.position_at(0.5)).is_equal(Vector2(50, 0))
	assert_that(walker.position_at(1.0)).is_equal(Vector2(100, 0))
	# El segundo tramo es más caro: avanzar 1 de costo recorre la mitad.
	assert_that(walker.position_at(2.0)).is_equal(Vector2(100, 50))


func test_position_is_clamped_to_the_ends() -> void:
	var walker: RouteWalker = _walker()
	assert_that(walker.position_at(-1.0)).is_equal(Vector2(0, 0))
	assert_that(walker.position_at(99.0)).is_equal(Vector2(100, 100))
	assert_bool(walker.is_finished(3.0)).is_true()
	assert_bool(walker.is_finished(2.9)).is_false()


func test_heading_follows_current_segment() -> void:
	var walker: RouteWalker = _walker()
	assert_that(walker.heading_at(0.5)).is_equal(Vector2.RIGHT)
	assert_that(walker.heading_at(2.0)).is_equal(Vector2.DOWN)
	assert_that(walker.heading_at(3.0)).is_equal(Vector2.DOWN)


func test_segment_index_and_cost_to_point() -> void:
	var walker: RouteWalker = _walker()
	assert_int(walker.segment_index_at(0.5)).is_equal(0)
	assert_int(walker.segment_index_at(1.5)).is_equal(1)
	assert_int(walker.segment_index_at(3.0)).is_equal(1)
	assert_float(walker.cost_to_point(2)).is_equal(3.0)


func test_single_point_route_is_already_finished() -> void:
	var walker: RouteWalker = RouteWalker.new([Vector2(5, 5)], [])
	assert_float(walker.total_cost()).is_equal(0.0)
	assert_bool(walker.is_finished(0.0)).is_true()
	assert_that(walker.position_at(0.0)).is_equal(Vector2(5, 5))
	assert_that(walker.heading_at(0.0)).is_equal(Vector2.ZERO)


func test_remaining_points_start_at_the_taxi() -> void:
	var walker: RouteWalker = _walker()
	var rest: PackedVector2Array = walker.remaining_points(0.5)
	assert_int(rest.size()).is_equal(3)
	assert_that(rest[0]).is_equal(Vector2(50, 0))
	assert_that(rest[2]).is_equal(Vector2(100, 100))
	assert_int(walker.remaining_points(2.0).size()).is_equal(2)
	assert_int(walker.remaining_points(3.0).size()).is_equal(1)


func test_blocks_count_segments_whatever_their_cost() -> void:
	var walker: RouteWalker = _walker()
	assert_float(walker.blocks_at(0.0)).is_equal(0.0)
	assert_float(walker.blocks_at(0.5)).is_equal(0.5)
	# El segundo tramo cuesta 2: avanzar 1 de costo es media cuadra.
	assert_float(walker.blocks_at(2.0)).is_equal(1.5)
	assert_float(walker.blocks_at(99.0)).is_equal(2.0)
