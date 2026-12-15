extends GdUnitTestSuite
## Pruebas de ProgressionSnapshot: escribe y lee las secciones de la fase 2.


func test_write_and_read() -> void:
	var extra: ProgressionSnapshot = ProgressionSnapshot.new()
	extra.passenger_progress = {"aurelio": 2}
	extra.trips_since_special = 4
	extra.gold_bars = 7
	extra.chapter_index = 1
	extra.chapter_beat = 2
	extra.chapter_trips = 3
	extra.company_upgrades = {"dispatch": 2}
	extra.bakery_state = 2
	extra.bakery_loan_left = 750.0
	var data: Dictionary = {}
	extra.write(data)
	data = JSON.parse_string(JSON.stringify(data))
	var loaded: ProgressionSnapshot = ProgressionSnapshot.new()
	assert_bool(loaded.read(data)).is_true()
	assert_int(int(loaded.passenger_progress["aurelio"])).is_equal(2)
	assert_int(loaded.trips_since_special).is_equal(4)
	assert_int(loaded.gold_bars).is_equal(7)
	assert_int(loaded.chapter_index).is_equal(1)
	assert_int(loaded.chapter_beat).is_equal(2)
	assert_int(loaded.chapter_trips).is_equal(3)
	assert_int(int(loaded.company_upgrades["dispatch"])).is_equal(2)
	assert_int(loaded.bakery_state).is_equal(2)
	assert_float(loaded.bakery_loan_left).is_equal(750.0)


func test_missing_sections_fail() -> void:
	var data: Dictionary = {}
	ProgressionSnapshot.new().write(data)
	data.erase("passengers")
	assert_bool(ProgressionSnapshot.new().read(data)).is_false()
	data = {}
	ProgressionSnapshot.new().write(data)
	data["passengers"]["progress"] = []
	assert_bool(ProgressionSnapshot.new().read(data)).is_false()
	data = {}
	ProgressionSnapshot.new().write(data)
	data.erase("chapters")
	assert_bool(ProgressionSnapshot.new().read(data)).is_false()
