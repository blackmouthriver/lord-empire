extends GdUnitTestSuite
## Pruebas de TripRules: cuándo se puede aceptar y aviso de gasolina.


func test_free_taxi_with_route_can_accept() -> void:
	assert_int(TripRules.check_accept(false, true)).is_equal(TripRules.AcceptCheck.OK)


func test_busy_taxi_cannot_accept() -> void:
	assert_int(TripRules.check_accept(true, true)).is_equal(TripRules.AcceptCheck.BUSY)


func test_no_route_cannot_accept() -> void:
	assert_int(TripRules.check_accept(false, false)).is_equal(TripRules.AcceptCheck.NO_ROUTE)


func test_fuel_needed_counts_pickup_and_trip() -> void:
	assert_float(TripRules.fuel_needed(3, 6, 0.12)).is_equal_approx(1.08, 0.00001)


func test_fuel_warning_when_not_enough() -> void:
	assert_bool(TripRules.is_fuel_enough(1.0, 3, 6, 0.12)).is_false()
	assert_bool(TripRules.is_fuel_enough(1.08, 3, 6, 0.12)).is_true()
	assert_bool(TripRules.is_fuel_enough(5.0, 3, 6, 0.12)).is_true()


func test_broken_taxi_cannot_accept() -> void:
	assert_int(TripRules.check_accept(false, true, true)).is_equal(TripRules.AcceptCheck.BROKEN)


func test_cannot_accept_while_a_driver_has_the_taxi() -> void:
	assert_int(TripRules.check_accept(false, true, false, true)).is_equal(
		TripRules.AcceptCheck.CHAUFFEUR
	)
