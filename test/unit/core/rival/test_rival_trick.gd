extends GdUnitTestSuite
## Pruebas de RivalTrick (HU-42).

const SETTINGS: Dictionary = {"ad_cost": 800.0, "loyalty_hours": 4.0, "lawyer_cost": 2500.0}


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func test_picks_one_of_the_options_with_full_chance() -> void:
	var options: Array[RivalTrick.Kind] = [RivalTrick.Kind.FAKE_REVIEWS, RivalTrick.Kind.LAWSUIT]
	assert_array(options).contains([RivalTrick.pick(options, 1.0, _rng(3))])


func test_no_trick_without_chance_or_options() -> void:
	var options: Array[RivalTrick.Kind] = [RivalTrick.Kind.FAKE_REVIEWS]
	assert_int(RivalTrick.pick(options, 0.0, _rng(3))).is_equal(RivalTrick.Kind.NONE)
	var none: Array[RivalTrick.Kind] = []
	assert_int(RivalTrick.pick(none, 1.0, _rng(3))).is_equal(RivalTrick.Kind.NONE)


func test_reputation_loss_is_capped() -> void:
	assert_int(RivalTrick.reputation_loss(50, 6, 0.2)).is_equal(6)
	assert_int(RivalTrick.reputation_loss(20, 6, 0.2)).is_equal(4)
	assert_int(RivalTrick.reputation_loss(0, 6, 0.2)).is_equal(0)


func test_defense_costs() -> void:
	var reviews: float = RivalTrick.defense_cost(RivalTrick.Kind.FAKE_REVIEWS, SETTINGS, 10.0, 3)
	assert_float(reviews).is_equal(800.0)
	var loyalty: float = RivalTrick.defense_cost(RivalTrick.Kind.POACH_DRIVER, SETTINGS, 10.0, 3)
	assert_float(loyalty).is_equal(120.0)
	var lawyer: float = RivalTrick.defense_cost(RivalTrick.Kind.LAWSUIT, SETTINGS, 10.0, 3)
	assert_float(lawyer).is_equal(2500.0)
	assert_float(RivalTrick.defense_cost(RivalTrick.Kind.NONE, SETTINGS, 10.0, 3)).is_equal(0.0)


func test_lands_when_days_run_out() -> void:
	var trick: RivalTrick = RivalTrick.new(RivalTrick.Kind.FAKE_REVIEWS, 2)
	assert_bool(trick.end_day()).is_false()
	assert_bool(trick.end_day()).is_true()


func test_round_trip_and_bad_data() -> void:
	var trick: RivalTrick = RivalTrick.new(RivalTrick.Kind.LAWSUIT, 1, "fruit")
	trick.defended = true
	var copy: RivalTrick = RivalTrick.from_dict(JSON.parse_string(JSON.stringify(trick.to_dict())))
	assert_int(copy.kind).is_equal(RivalTrick.Kind.LAWSUIT)
	assert_int(copy.days_left).is_equal(1)
	assert_bool(copy.defended).is_true()
	assert_str(copy.target).is_equal("fruit")
	assert_object(RivalTrick.from_dict({"kind": 0, "days_left": 1})).is_null()
	assert_object(RivalTrick.from_dict({"kind": 9, "days_left": 1})).is_null()
	assert_object(RivalTrick.from_dict({"kind": 1, "days_left": "x"})).is_null()
