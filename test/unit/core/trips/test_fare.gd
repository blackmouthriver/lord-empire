extends GdUnitTestSuite
## Pruebas de Fare: pago y reputación al dejar al pasajero.


func test_on_time_pays_full() -> void:
	var paid: BigNumber = Fare.payout(BigNumber.from_float(68.0), true, 0.5)
	assert_float(paid.to_float()).is_equal_approx(68.0, 0.0001)


func test_late_pays_ratio() -> void:
	var paid: BigNumber = Fare.payout(BigNumber.from_float(68.0), false, 0.5)
	assert_float(paid.to_float()).is_equal_approx(34.0, 0.0001)


func test_reputation_goes_up_on_time_and_down_when_late() -> void:
	assert_int(Fare.reputation_delta(true, 1, 1)).is_equal(1)
	assert_int(Fare.reputation_delta(false, 1, 2)).is_equal(-2)
