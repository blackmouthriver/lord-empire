extends GdUnitTestSuite
## Pruebas de RivalShopRules (HU-61).


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func test_picks_a_free_shop_with_full_chance() -> void:
	var free: Array[String] = ["fruit", "gas"]
	assert_array(free).contains([RivalShopRules.pick(free, 1.0, _rng(5))])


func test_no_pick_without_chance_or_shops() -> void:
	var free: Array[String] = ["fruit"]
	assert_str(RivalShopRules.pick(free, 0.0, _rng(5))).is_empty()
	var none: Array[String] = []
	assert_str(RivalShopRules.pick(none, 1.0, _rng(5))).is_empty()


func test_takeover_costs_more() -> void:
	assert_float(RivalShopRules.takeover_cost(1000.0, 1.5)).is_equal(1500.0)
	assert_float(RivalShopRules.takeover_cost(1000.0, 0.5)).is_equal(1000.0)
