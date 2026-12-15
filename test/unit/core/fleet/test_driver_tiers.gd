extends GdUnitTestSuite
## Pruebas de DriverTiers (HU-52): niveles de los conductores y cuándo suben.


func _list() -> Array:
	return [
		{"name_key": "T0", "efficiency": -0.1, "speed": -0.1, "salary": 0.5, "trips_to_next": 3},
		{"name_key": "T1", "efficiency": 0.0, "speed": 0.0, "salary": 1.0, "trips_to_next": 5},
		{"name_key": "T2", "efficiency": 0.2, "speed": 0.3, "salary": 2.0, "trips_to_next": 0},
	]


func test_reads_each_tier() -> void:
	var tiers: DriverTiers = DriverTiers.from_list(_list())
	assert_int(tiers.count()).is_equal(3)
	assert_str(tiers.name_key(2)).is_equal("T2")
	assert_float(tiers.efficiency(0)).is_equal(-0.1)
	assert_float(tiers.speed(2)).is_equal(0.3)
	assert_float(tiers.salary_factor(9)).is_equal(2.0)
	assert_int(tiers.clamp_tier(-1)).is_equal(0)
	assert_int(tiers.trips_to_next(0)).is_equal(3)
	assert_int(tiers.trips_to_next(2)).is_equal(0)
	assert_bool(tiers.is_valid()).is_true()


func test_promotion_needs_enough_trips_and_stops_at_the_top() -> void:
	var tiers: DriverTiers = DriverTiers.from_list(_list())
	assert_int(tiers.promoted(0, 2)).is_equal(0)
	assert_int(tiers.promoted(0, 3)).is_equal(1)
	assert_int(tiers.promoted(1, 5)).is_equal(2)
	assert_int(tiers.promoted(2, 999)).is_equal(2)


func test_bad_tiers_are_rejected() -> void:
	assert_object(DriverTiers.from_list([])).is_null()
	var bad: Array = _list()
	bad[0]["salary"] = 0
	assert_object(DriverTiers.from_list(bad)).is_null()
	bad = _list()
	bad[1]["speed"] = -1.0
	assert_object(DriverTiers.from_list(bad)).is_null()
	bad = _list()
	bad[2].erase("name_key")
	assert_object(DriverTiers.from_list(bad)).is_null()
