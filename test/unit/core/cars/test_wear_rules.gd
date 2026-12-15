extends GdUnitTestSuite
## Pruebas de WearRules: subida, riesgo, falla con semilla fija y costo de reparación.

const THRESHOLD: float = 0.7
const FULL_COST: float = 120.0
const CHANCE: float = 0.15


func test_wear_goes_up_and_stays_in_range() -> void:
	assert_float(WearRules.add(0.1, 0.02)).is_equal_approx(0.12, 0.0001)
	assert_float(WearRules.add(0.99, 0.05)).is_equal(WearRules.MAX_WEAR)
	assert_float(WearRules.add(0.01, -0.05)).is_equal(0.0)


func test_risky_only_above_threshold() -> void:
	assert_bool(WearRules.is_risky(0.7, THRESHOLD)).is_false()
	assert_bool(WearRules.is_risky(0.71, THRESHOLD)).is_true()


func test_never_breaks_below_threshold() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 1
	for i: int in 1000:
		assert_bool(WearRules.rolls_breakdown(0.5, THRESHOLD, 1.0, rng)).is_false()


func test_breakdown_chance_with_fixed_seed() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 20261215
	var breakdowns: int = 0
	for i: int in 1000:
		if WearRules.rolls_breakdown(0.8, THRESHOLD, CHANCE, rng):
			breakdowns += 1
	# 15 % de 1.000 = 150; margen de ±40 (más de 3 desviaciones estándar).
	assert_int(breakdowns).is_between(110, 190)


func test_repair_cost_grows_with_wear() -> void:
	assert_bool(WearRules.repair_cost(0.0, FULL_COST).is_zero()).is_true()
	assert_float(WearRules.repair_cost(0.7, FULL_COST).to_float()).is_equal(84.0)
	assert_float(WearRules.repair_cost(1.0, FULL_COST).to_float()).is_equal(FULL_COST)
	assert_float(WearRules.repair_cost(0.101, FULL_COST).to_float()).is_equal(13.0)


func test_emergency_repair_leaves_wear_at_threshold() -> void:
	assert_float(WearRules.emergency_wear(0.9, THRESHOLD)).is_equal(THRESHOLD)
	assert_float(WearRules.emergency_wear(0.4, THRESHOLD)).is_equal(0.4)
