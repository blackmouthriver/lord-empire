extends GdUnitTestSuite
## Pruebas de CityLayout: de la cuadrícula del grafo a posiciones del mapa dibujado.


func _layout() -> CityLayout:
	return CityLayout.new(3, 2, 100.0, 50.0, 20.0)


func test_map_size_includes_margins() -> void:
	assert_that(_layout().map_size()).is_equal(Vector2(300.0, 200.0))
	assert_that(_layout().map_rect()).is_equal(Rect2(0.0, 0.0, 300.0, 200.0))


func test_grid_to_world_puts_intersections_on_the_street_grid() -> void:
	var layout: CityLayout = _layout()
	assert_that(layout.grid_to_world(Vector2i(0, 0))).is_equal(Vector2(50.0, 50.0))
	assert_that(layout.grid_to_world(Vector2i(2, 1))).is_equal(Vector2(250.0, 150.0))


func test_contains_grid_position() -> void:
	var layout: CityLayout = _layout()
	assert_bool(layout.contains(Vector2i(2, 1))).is_true()
	assert_bool(layout.contains(Vector2i(3, 0))).is_false()
	assert_bool(layout.contains(Vector2i(0, -1))).is_false()


func test_one_block_between_each_four_intersections() -> void:
	var blocks: Array[Rect2] = _layout().block_rects()
	assert_int(blocks.size()).is_equal(2)
	# Bloque entre (0,0) y (1,1): de 50 a 150, menos media calle a cada lado.
	assert_that(blocks[0]).is_equal(Rect2(60.0, 60.0, 80.0, 80.0))


func test_from_dict_reads_layout_values() -> void:
	var data: Dictionary = {
		"columns": 3, "rows": 2, "cell_size": 100, "margin": 50, "street_width": 20
	}
	var layout: CityLayout = CityLayout.from_dict(data)
	assert_int(layout.columns).is_equal(3)
	assert_that(layout.map_size()).is_equal(Vector2(300.0, 200.0))


func test_world_to_grid_returns_nearest_intersection() -> void:
	var layout: CityLayout = _layout()
	assert_that(layout.world_to_grid(Vector2(55.0, 40.0))).is_equal(Vector2i(0, 0))
	assert_that(layout.world_to_grid(Vector2(240.0, 160.0))).is_equal(Vector2i(2, 1))
	# Fuera del mapa se queda en el borde de la cuadrícula.
	assert_that(layout.world_to_grid(Vector2(-500.0, 900.0))).is_equal(Vector2i(0, 1))


func test_offsets_move_intersections_and_nearest_still_works() -> void:
	var data: Dictionary = {
		"columns": 3,
		"rows": 2,
		"cell_size": 100,
		"margin": 50,
		"street_width": 20,
		"node_offsets": [[0, 0], [30, -10], [0, 0], [0, 0], [0, 0], [0, 0]],
	}
	var layout: CityLayout = CityLayout.from_dict(data)
	assert_that(layout.grid_to_world(Vector2i(1, 0))).is_equal(Vector2(180.0, 40.0))
	assert_that(layout.world_to_grid(Vector2(178.0, 42.0))).is_equal(Vector2i(1, 0))
	assert_that(layout.grid_point(Vector2(0.5, 0.0))).is_equal(Vector2(115.0, 45.0))


func test_place_in_block_anchors_and_shrinks_to_fit() -> void:
	var layout: CityLayout = _layout()
	# Manzana (0,0): de 60 a 140.
	assert_that(layout.place_in_block(Vector2i.ZERO, Vector2(20, 10), Vector2.ONE, 0.0)).is_equal(
		Rect2(120.0, 130.0, 20.0, 10.0)
	)
	var big: Rect2 = layout.place_in_block(Vector2i.ZERO, Vector2(160, 80), Vector2.ZERO, 0.0)
	assert_that(big).is_equal(Rect2(60.0, 60.0, 80.0, 40.0))
	assert_that(layout.block_quad(Vector2i.ZERO)[0]).is_equal(Vector2(60.0, 60.0))
