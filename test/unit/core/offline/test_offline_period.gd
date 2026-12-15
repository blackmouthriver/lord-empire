extends GdUnitTestSuite

const HOUR_S: float = 3600.0


func test_pays_the_time_away() -> void:
	var period: OfflinePeriod = OfflinePeriod.between(1000.0, 1000.0 + 600.0, 2.0 * HOUR_S)
	assert_float(period.seconds).is_equal(600.0)
	assert_bool(period.clock_rewound).is_false()


func test_caps_at_max_hours() -> void:
	var period: OfflinePeriod = OfflinePeriod.between(0.0, 10.0 * HOUR_S, 2.0 * HOUR_S)
	assert_float(period.seconds).is_equal(2.0 * HOUR_S)


func test_clock_going_back_pays_nothing() -> void:
	var period: OfflinePeriod = OfflinePeriod.between(5000.0, 4000.0, 2.0 * HOUR_S)
	assert_float(period.seconds).is_equal(0.0)
	assert_bool(period.clock_rewound).is_true()


func test_minimum_time() -> void:
	assert_bool(OfflinePeriod.between(0.0, 59.0, HOUR_S).is_at_least(60.0)).is_false()
	assert_bool(OfflinePeriod.between(0.0, 60.0, HOUR_S).is_at_least(60.0)).is_true()
	assert_bool(OfflinePeriod.between(10.0, 5.0, HOUR_S).is_at_least(0.0)).is_false()
