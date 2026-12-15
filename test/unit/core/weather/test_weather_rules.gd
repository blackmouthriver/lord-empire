extends GdUnitTestSuite
## Pruebas de WeatherRules: lectura de config, hora pico y avenidas.

const Fixture: GDScript = preload("res://test/unit/core/weather/weather_fixture.gd")


func _data() -> Dictionary:
	return Fixture.data()


func test_reads_config() -> void:
	var rules: WeatherRules = WeatherRules.from_dict(_data())
	assert_int(rules.seed).is_equal(7)
	assert_int(rules.rush_hours.size()).is_equal(2)
	assert_float(rules.rush_factor).is_equal(2.5)
	assert_array(rules.avenue_columns).contains_exactly([4])
	assert_float(rules.rain_pay_factor).is_equal(1.3)


func test_rejects_bad_config() -> void:
	assert_object(WeatherRules.from_dict({})).is_null()
	var bad: Dictionary = _data()
	bad["rush_hours"] = [[9, 7]]
	assert_object(WeatherRules.from_dict(bad)).is_null()
	bad = _data()
	bad["rain_factor"] = 0
	assert_object(WeatherRules.from_dict(bad)).is_null()
	bad = _data()
	bad["avenue_rows"] = ["ocho"]
	assert_object(WeatherRules.from_dict(bad)).is_null()
	bad = _data()
	bad["rain_max_hours"] = 1
	assert_object(WeatherRules.from_dict(bad)).is_null()


func test_is_valid() -> void:
	var rules: WeatherRules = WeatherRules.from_dict(_data())
	assert_bool(rules.is_valid()).is_true()
	rules.rain_chance = 2.0
	assert_bool(rules.is_valid()).is_false()


func test_rush_hour_bands() -> void:
	var rules: WeatherRules = WeatherRules.from_dict(_data())
	assert_bool(rules.is_rush_hour(6.9)).is_false()
	assert_bool(rules.is_rush_hour(7.0)).is_true()
	assert_bool(rules.is_rush_hour(9.0)).is_false()
	assert_bool(rules.is_rush_hour(18.5)).is_true()


func test_avenue_streets() -> void:
	var rules: WeatherRules = WeatherRules.from_dict(_data())
	assert_bool(rules.is_avenue_street(Vector2i(4, 2), Vector2i(4, 3))).is_true()
	assert_bool(rules.is_avenue_street(Vector2i(4, 2), Vector2i(5, 2))).is_false()
	assert_bool(rules.is_avenue_street(Vector2i(1, 8), Vector2i(2, 8))).is_true()
	assert_bool(rules.is_avenue_street(Vector2i(1, 7), Vector2i(1, 8))).is_false()
