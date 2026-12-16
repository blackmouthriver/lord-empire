extends GdUnitTestSuite
## Pruebas de ShopHistory (HU-80): ganancia por día de cada negocio.


func test_days_roll_and_keep_the_last_ones() -> void:
	var history: ShopHistory = ShopHistory.new()
	history.add("fruit", 100.0)
	history.add("fruit", -30.0)
	assert_array(history.series("fruit")).is_equal([70.0])
	for day: int in 4:
		history.end_day(3)
		history.add("fruit", float(day))
	assert_array(history.series("fruit")).is_equal([0.0, 1.0, 2.0, 3.0])
	assert_array(history.series("tv")).is_equal([0.0])


func test_save_round_trip() -> void:
	var history: ShopHistory = ShopHistory.new()
	history.add("fruit", 50.0)
	history.end_day(7)
	history.add("fruit", -5.0)
	var data: Variant = JSON.parse_string(JSON.stringify(history.to_dict()))
	var back: ShopHistory = ShopHistory.from_dict(data)
	assert_array(back.series("fruit")).is_equal([50.0, -5.0])
	assert_object(ShopHistory.from_dict({"today": {"a": "x"}, "days": {}})).is_null()
	assert_object(ShopHistory.from_dict({"today": {}, "days": {"a": 3}})).is_null()
	assert_object(ShopHistory.from_dict({})).is_null()
