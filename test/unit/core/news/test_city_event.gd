extends GdUnitTestSuite
## Pruebas de CityEvent (HU-60).

const SETTINGS: Dictionary = {
	"weights": {"traffic": 1.0, "closure": 0.0, "protest": 1.0, "stock": 1.0},
	"durations_minutes": {"traffic": 2, "closure": 1, "protest": 3, "stock": 0.5},
	"max_stock_pct": 8,
	"traffic_factor": 3.0,
	"closure_factor": 50.0,
}


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func test_picks_only_kinds_with_weight_and_targets() -> void:
	var rng: RandomNumberGenerator = _rng(60)
	for i: int in 50:
		var event: CityEvent = CityEvent.pick(SETTINGS, 10, 0, 3, rng)
		assert_int(event.kind).is_not_equal(CityEvent.Kind.CLOSURE)
		assert_int(event.kind).is_not_equal(CityEvent.Kind.PROTEST)


func test_nothing_to_pick() -> void:
	assert_object(CityEvent.pick({}, 10, 5, 3, _rng(1))).is_null()
	assert_object(CityEvent.pick(SETTINGS, 0, 0, 0, _rng(1))).is_null()


func test_stock_change_within_limit() -> void:
	var settings: Dictionary = SETTINGS.duplicate(true)
	settings["weights"] = {"stock": 1.0}
	var rng: RandomNumberGenerator = _rng(9)
	for i: int in 30:
		var event: CityEvent = CityEvent.pick(settings, 0, 0, 3, rng)
		assert_int(absi(event.change_pct)).is_between(1, 8)
		assert_int(event.target).is_between(0, 2)
		assert_float(event.duration_s).is_equal(30.0)


func test_ends_after_its_time() -> void:
	var event: CityEvent = CityEvent.new(CityEvent.Kind.PROTEST, 1, 60.0)
	assert_bool(event.advance(30.0)).is_false()
	assert_bool(event.advance(30.0)).is_true()


func test_street_factor_only_on_its_street() -> void:
	var traffic: CityEvent = CityEvent.new(CityEvent.Kind.TRAFFIC, 4, 60.0)
	assert_float(traffic.street_factor(4, SETTINGS)).is_equal(3.0)
	assert_float(traffic.street_factor(5, SETTINGS)).is_equal(1.0)
	var closure: CityEvent = CityEvent.new(CityEvent.Kind.CLOSURE, 4, 60.0)
	assert_float(closure.street_factor(4, SETTINGS)).is_equal(50.0)
	var protest: CityEvent = CityEvent.new(CityEvent.Kind.PROTEST, 4, 60.0)
	assert_float(protest.street_factor(4, SETTINGS)).is_equal(1.0)
