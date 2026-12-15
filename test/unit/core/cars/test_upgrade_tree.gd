extends GdUnitTestSuite
## Pruebas de UpgradeTree: requisitos, precio que sube y taxi mejorado.

const GROWTH: float = 1.15


func _tree() -> UpgradeTree:
	return (
		UpgradeTree
		. from_list(
			[
				{
					"id": "engine",
					"name_key": "E",
					"stat": "speed",
					"step": 0.1,
					"max_level": 2,
					"base_cost": 600
				},
				{
					"id": "tank",
					"name_key": "T",
					"stat": "tank",
					"step": 1.5,
					"max_level": 3,
					"base_cost": 800,
					"requires": "engine"
				},
				"basura",
			]
		)
	)


func _rich() -> BigNumber:
	return BigNumber.from_float(1.0e6)


func _spec() -> CarSpec:
	var spec: CarSpec = CarSpec.new()
	spec.id = "own"
	spec.seconds_per_unit = 1.5
	spec.tank_liters = 6.0
	return spec


func test_from_list_skips_bad_items_and_keeps_order() -> void:
	var ids: Array[String] = []
	for track: UpgradeTrack in _tree().tracks():
		ids.append(track.id)
	assert_array(ids).contains_exactly(["engine", "tank"])


func test_find_returns_null_for_unknown() -> void:
	assert_object(_tree().find("tank")).is_not_null()
	assert_object(_tree().find("wings")).is_null()


func test_level_of_and_total_levels() -> void:
	var levels: Dictionary = {"engine": 2, "tank": 1}
	assert_int(UpgradeTree.level_of(levels, "engine")).is_equal(2)
	assert_int(UpgradeTree.level_of(levels, "wings")).is_equal(0)
	assert_int(UpgradeTree.total_levels(levels)).is_equal(3)


func test_next_cost_grows_with_level_and_total() -> void:
	var tree: UpgradeTree = _tree()
	assert_float(tree.next_cost("engine", {}, GROWTH).to_float()).is_equal_approx(600.0, 0.01)
	var second: float = tree.next_cost("engine", {"engine": 1}, GROWTH).to_float()
	assert_float(second).is_equal_approx(roundf(600.0 * 2.0 * GROWTH), 0.01)
	var tank: float = tree.next_cost("tank", {"engine": 1}, GROWTH).to_float()
	assert_float(tank).is_equal_approx(roundf(800.0 * GROWTH), 0.01)


func test_check_requires_previous_branch_money_and_max() -> void:
	var tree: UpgradeTree = _tree()
	assert_int(tree.check("tank", {}, _rich(), GROWTH)).is_equal(UpgradeTree.Check.LOCKED)
	assert_int(tree.check("tank", {"engine": 1}, _rich(), GROWTH)).is_equal(UpgradeTree.Check.OK)
	var poor: BigNumber = BigNumber.from_float(599.0)
	assert_int(tree.check("engine", {}, poor, GROWTH)).is_equal(UpgradeTree.Check.NO_MONEY)
	var maxed: UpgradeTree.Check = tree.check("engine", {"engine": 2}, _rich(), GROWTH)
	assert_int(maxed).is_equal(UpgradeTree.Check.MAXED)
	assert_int(tree.check("wings", {}, _rich(), GROWTH)).is_equal(UpgradeTree.Check.UNKNOWN)


func test_apply_returns_an_upgraded_copy() -> void:
	var base: CarSpec = _spec()
	var spec: CarSpec = _tree().apply(base, {"engine": 1, "tank": 2})
	assert_float(spec.seconds_per_unit).is_equal_approx(1.5 / 1.1, 0.0001)
	assert_float(spec.tank_liters).is_equal_approx(9.0, 0.0001)
	assert_float(base.tank_liters).is_equal(6.0)


func test_maxed_levels_and_is_valid_levels() -> void:
	var tree: UpgradeTree = _tree()
	var maxed: Dictionary = tree.maxed_levels()
	assert_dict(maxed).is_equal({"engine": 2, "tank": 3})
	assert_bool(tree.is_valid_levels(maxed)).is_true()
	assert_bool(tree.is_valid_levels({"engine": 3})).is_false()
	assert_bool(tree.is_valid_levels({"wings": 1})).is_false()
	assert_bool(tree.is_valid_levels({"engine": -1})).is_false()
	assert_bool(tree.is_valid_levels({"engine": "dos"})).is_false()


func test_bonus_adds_the_steps_of_one_stat() -> void:
	var tree: UpgradeTree = (
		UpgradeTree
		. from_list(
			[
				{
					"id": "bed",
					"name_key": "B",
					"stat": "xp",
					"step": 0.05,
					"max_level": 3,
					"base_cost": 1
				},
				{
					"id": "shop",
					"name_key": "S",
					"stat": "repair",
					"step": 0.1,
					"max_level": 3,
					"base_cost": 1
				},
			]
		)
	)
	var levels: Dictionary = {"bed": 2, "shop": 1}
	assert_float(tree.bonus(UpgradeTrack.Stat.XP, levels)).is_equal_approx(0.1, 0.0001)
	assert_float(tree.bonus(UpgradeTrack.Stat.REPAIR, levels)).is_equal_approx(0.1, 0.0001)
	assert_float(tree.bonus(UpgradeTrack.Stat.SPEED, levels)).is_equal(0.0)
