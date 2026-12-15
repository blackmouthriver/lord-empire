extends GdUnitTestSuite
## Pruebas de WeatherState: hora del día, lluvia con semilla, aviso, hora pico y efectos.

const Fixture: GDScript = preload("res://test/unit/core/weather/weather_fixture.gd")
const DAY_S: float = 240.0


func _rules() -> WeatherRules:
	return WeatherRules.from_dict(Fixture.data())


func _rainy_day(rules: WeatherRules) -> int:
	for day: int in 50:
		if WeatherState.rain_for_day(day, rules) != Vector2.ZERO:
			return day
	return -1


func test_hour_and_day_from_game_time() -> void:
	var state: WeatherState = WeatherState.at(DAY_S * 2.5, DAY_S, _rules())
	assert_int(state.day).is_equal(2)
	assert_float(state.hour).is_equal_approx(12.0, 0.001)
	assert_int(WeatherState.at(-5.0, DAY_S, _rules()).day).is_equal(0)


func test_rain_is_the_same_for_the_same_day() -> void:
	var rules: WeatherRules = _rules()
	assert_vector(WeatherState.rain_for_day(3, rules)).is_equal(WeatherState.rain_for_day(3, rules))


func test_rain_fits_in_the_day_and_never_with_zero_chance() -> void:
	var rules: WeatherRules = _rules()
	for day: int in 30:
		var rain: Vector2 = WeatherState.rain_for_day(day, rules)
		if rain != Vector2.ZERO:
			assert_float(rain.y - rain.x).is_between(2.0, 4.0)
			assert_float(rain.y).is_less_equal(24.0)
	rules.rain_chance = 0.0
	for day: int in 30:
		assert_vector(WeatherState.rain_for_day(day, rules)).is_equal(Vector2.ZERO)


func test_raining_and_warning() -> void:
	var rules: WeatherRules = _rules()
	var day: int = _rainy_day(rules)
	assert_int(day).is_greater_equal(0)
	var rain: Vector2 = WeatherState.rain_for_day(day, rules)
	var hour_s: float = DAY_S / 24.0
	var during: WeatherState = WeatherState.at(day * DAY_S + (rain.x + 0.5) * hour_s, DAY_S, rules)
	assert_bool(during.raining).is_true()
	var before: WeatherState = WeatherState.at(day * DAY_S + (rain.x - 0.5) * hour_s, DAY_S, rules)
	assert_bool(before.raining).is_false()
	assert_bool(before.rain_soon).is_true()


func test_rush_only_slows_avenues() -> void:
	var rules: WeatherRules = _rules()
	rules.rain_chance = 0.0
	var rush: WeatherState = WeatherState.at(DAY_S * 8.0 / 24.0, DAY_S, rules)
	assert_bool(rush.rush).is_true()
	assert_float(rush.street_factor(Vector2i(4, 1), Vector2i(4, 2), rules)).is_equal(2.5)
	assert_float(rush.street_factor(Vector2i(3, 1), Vector2i(3, 2), rules)).is_equal(1.0)


func test_rain_slows_every_street_and_changes_orders() -> void:
	var rules: WeatherRules = _rules()
	var state: WeatherState = WeatherState.new()
	state.raining = true
	assert_float(state.street_factor(Vector2i(3, 1), Vector2i(3, 2), rules)).is_equal(1.3)
	var conditions: OrderConditions = state.order_conditions(rules)
	assert_float(conditions.spawn_factor).is_equal(0.7)
	assert_float(conditions.pay_factor).is_equal(1.3)
	state.raining = false
	assert_float(state.order_conditions(rules).pay_factor).is_equal(1.0)


func test_differs_from() -> void:
	var a: WeatherState = WeatherState.new()
	var b: WeatherState = WeatherState.new()
	assert_bool(a.differs_from(null)).is_true()
	assert_bool(a.differs_from(b)).is_false()
	b.rush = true
	assert_bool(a.differs_from(b)).is_true()
