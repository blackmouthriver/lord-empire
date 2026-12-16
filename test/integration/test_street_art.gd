extends GdUnitTestSuite
## Integración (HU-75): dibujos de la calle con texturas reemplazables.


func test_every_car_and_passenger_texture_exists() -> void:
	for shape: String in StreetArt.SHAPES:
		assert_object(StreetArt.texture("cars/body_" + shape)).is_not_null()
		assert_object(StreetArt.texture("cars/detail_" + shape)).is_not_null()
	for name: String in [
		"cars/taxi_trim",
		"people/passenger_base",
		"people/passenger_shirt",
		"people/passenger_top_a",
		"people/passenger_top_b",
		"people/bubble_taxi",
	]:
		assert_object(StreetArt.texture(name)).is_not_null()


func test_agency_cars_have_distinct_shapes() -> void:
	assert_str(StreetArt.shape_for("compact")).is_equal("compact")
	assert_str(StreetArt.shape_for("executive")).is_equal("executive")
	assert_str(StreetArt.shape_for("own_taxi")).is_equal("sedan")
	assert_str(StreetArt.shape_for("unknown")).is_equal(StreetArt.DEFAULT_SHAPE)


func test_passenger_waves_between_two_frames() -> void:
	var frames: Array[int] = []
	for step: int in 4:
		frames.append(StreetArt.wave_frame(step / StreetArt.WAVE_HZ))
	assert_array(frames).contains_exactly([0, 1, 0, 1])
