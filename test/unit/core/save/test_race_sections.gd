extends GdUnitTestSuite
## Pruebas de RaceSections (sprint 23): guardado de la lucha por la ciudad y la fundación.


func test_round_trip() -> void:
	var sections: RaceSections = RaceSections.new()
	sections.standing.danger_days = 2
	sections.standing.losses = 1
	sections.yesterday = PackedFloat32Array([0.25, 0.5])
	sections.founding.found("Taxis Rivas", 1, 6, 20803, 3, 22)
	var data: Dictionary = {}
	sections.write(data)
	var back: RaceSections = RaceSections.new()
	assert_bool(back.read(JSON.parse_string(JSON.stringify(data)))).is_true()
	assert_int(back.standing.danger_days).is_equal(2)
	assert_int(back.standing.losses).is_equal(1)
	assert_array(Array(back.yesterday)).is_equal([0.25, 0.5])
	assert_str(back.founding.company_name).is_equal("Taxis Rivas")


func test_old_saves_start_empty() -> void:
	var back: RaceSections = RaceSections.new()
	assert_bool(back.read({})).is_true()
	assert_int(back.standing.losses).is_equal(0)
	assert_bool(back.founding.is_founded()).is_false()


func test_bad_data_is_rejected() -> void:
	assert_bool(RaceSections.new().read({"city_race": 3})).is_false()
	var bad_share: Dictionary = {
		"city_race": {"standing": {"danger_days": 0, "losses": 0}, "yesterday": ["x"]}
	}
	assert_bool(RaceSections.new().read(bad_share)).is_false()
	assert_bool(RaceSections.new().read({"founding": {"name": 1}})).is_false()
