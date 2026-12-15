extends GdUnitTestSuite
## Pruebas de HeadquartersRules (HU-49): niveles de la sede, requisitos y cupos.


func _levels() -> Array:
	return [
		{"name_key": "HQ_GARAGE", "cost": 0, "min_level": 0, "min_drivers": 0, "max_cars": 5},
		{"name_key": "HQ_OFFICE", "cost": 1000, "min_level": 10, "min_drivers": 2, "max_cars": 8},
	]


func test_reads_levels_and_slots() -> void:
	var rules: HeadquartersRules = HeadquartersRules.from_list(_levels())
	assert_int(rules.level_count()).is_equal(2)
	assert_str(rules.name_key(1)).is_equal("HQ_OFFICE")
	assert_int(rules.max_cars(0)).is_equal(5)
	assert_int(rules.max_cars(9)).is_equal(8)
	assert_int(rules.clamp_level(-3)).is_equal(0)
	assert_float(rules.next_cost(0)).is_equal(1000.0)
	assert_float(rules.next_cost(1)).is_equal(0.0)
	assert_int(rules.next_min_level(0)).is_equal(10)
	assert_int(rules.next_min_drivers(0)).is_equal(2)
	assert_int(rules.next_min_level(1)).is_equal(0)
	assert_int(rules.next_min_drivers(1)).is_equal(0)


func test_bad_levels_are_rejected() -> void:
	assert_object(HeadquartersRules.from_list([])).is_null()
	var paid_garage: Array = _levels()
	paid_garage[0]["cost"] = 50
	assert_object(HeadquartersRules.from_list(paid_garage)).is_null()
	var fewer_slots: Array = _levels()
	fewer_slots[1]["max_cars"] = 2
	assert_object(HeadquartersRules.from_list(fewer_slots)).is_null()
	var missing: Array = _levels()
	missing[1].erase("min_drivers")
	assert_object(HeadquartersRules.from_list(missing)).is_null()
	assert_bool(HeadquartersRules.from_list(_levels()).is_valid()).is_true()


func test_upgrade_needs_level_drivers_and_money() -> void:
	var rules: HeadquartersRules = HeadquartersRules.from_list(_levels())
	assert_int(rules.check(0, 5000.0, 5, 3)).is_equal(HeadquartersRules.Check.NEEDS_LEVEL)
	assert_int(rules.check(0, 5000.0, 10, 1)).is_equal(HeadquartersRules.Check.NEEDS_DRIVERS)
	assert_int(rules.check(0, 500.0, 10, 2)).is_equal(HeadquartersRules.Check.NO_MONEY)
	assert_int(rules.check(0, 1000.0, 10, 2)).is_equal(HeadquartersRules.Check.OK)
	assert_int(rules.check(1, 1e9, 99, 99)).is_equal(HeadquartersRules.Check.MAXED)
