extends GdUnitTestSuite
## Pruebas de CityLayout: medidas del mapa de la ciudad.


func _layout() -> CityLayout:
	return CityLayout.from_dict({"size": [300.0, 200.0], "block_px": 50.0, "px_per_m": 1.5})


func test_map_size_and_rect() -> void:
	assert_that(_layout().map_size()).is_equal(Vector2(300.0, 200.0))
	assert_that(_layout().map_rect()).is_equal(Rect2(0.0, 0.0, 300.0, 200.0))


func test_blocks_turn_pixels_into_game_units() -> void:
	assert_float(_layout().blocks(125.0)).is_equal(2.5)


func test_bad_values_are_clamped() -> void:
	var layout: CityLayout = CityLayout.from_dict({})
	assert_float(layout.block_px).is_equal(1.0)
	assert_that(layout.map_size()).is_equal(Vector2.ZERO)
