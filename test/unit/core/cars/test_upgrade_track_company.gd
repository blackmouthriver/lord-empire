extends GdUnitTestSuite
## Pruebas de las ramas de mejoras de la empresa (HU-31) en UpgradeTrack y UpgradeTree.


func _track(stat: String, step: float, max_level: int) -> Dictionary:
	return {
		"id": stat,
		"name_key": "K",
		"stat": stat,
		"step": step,
		"max_level": max_level,
		"base_cost": 100,
	}


func test_company_stats_are_read() -> void:
	assert_int(UpgradeTrack.from_dict(_track("dispatch", 0.1, 3)).stat).is_equal(
		UpgradeTrack.Stat.DISPATCH
	)
	assert_int(UpgradeTrack.from_dict(_track("driver_speed", 0.1, 3)).stat).is_equal(
		UpgradeTrack.Stat.DRIVER_SPEED
	)
	assert_int(UpgradeTrack.from_dict(_track("salary", 0.1, 3)).stat).is_equal(
		UpgradeTrack.Stat.SALARY
	)


func test_discounts_cannot_reach_one_hundred_percent() -> void:
	assert_object(UpgradeTrack.from_dict(_track("dispatch", 0.4, 3))).is_null()
	assert_object(UpgradeTrack.from_dict(_track("salary", 0.5, 2))).is_null()
	assert_object(UpgradeTrack.from_dict(_track("driver_speed", 0.5, 3))).is_not_null()


func test_company_bonus_adds_levels() -> void:
	var tree: UpgradeTree = UpgradeTree.from_list(
		[_track("dispatch", 0.1, 3), _track("salary", 0.1, 3)]
	)
	var levels: Dictionary = {"dispatch": 2, "salary": 1}
	assert_float(tree.bonus(UpgradeTrack.Stat.DISPATCH, levels)).is_equal_approx(0.2, 0.0001)
	assert_float(tree.bonus(UpgradeTrack.Stat.SALARY, levels)).is_equal_approx(0.1, 0.0001)


func test_central_needs_a_player_level() -> void:
	var data: Dictionary = _track("central", 0.15, 1)
	data["min_level"] = 30
	var track: UpgradeTrack = UpgradeTrack.from_dict(data)
	assert_int(track.stat).is_equal(UpgradeTrack.Stat.CENTRAL)
	assert_int(track.min_level).is_equal(30)
	var tree: UpgradeTree = UpgradeTree.from_list([data])
	var money: BigNumber = BigNumber.from_float(1000.0)
	assert_int(tree.check("central", {}, money, 1.0, 29)).is_equal(UpgradeTree.Check.NEEDS_LEVEL)
	assert_int(tree.check("central", {}, money, 1.0, 30)).is_equal(UpgradeTree.Check.OK)
	data["min_level"] = -1
	assert_object(UpgradeTrack.from_dict(data)).is_null()


func test_track_can_need_a_headquarters_level() -> void:
	var data: Dictionary = _track("central", 0.15, 1)
	data["min_hq"] = 2
	assert_int(UpgradeTrack.from_dict(data).min_hq).is_equal(2)
	var tree: UpgradeTree = UpgradeTree.from_list([data])
	var money: BigNumber = BigNumber.from_float(1000.0)
	assert_int(tree.check("central", {}, money, 1.0, 0, 1)).is_equal(UpgradeTree.Check.NEEDS_HQ)
	assert_int(tree.check("central", {}, money, 1.0, 0, 2)).is_equal(UpgradeTree.Check.OK)
	data["min_hq"] = -1
	assert_object(UpgradeTrack.from_dict(data)).is_null()
