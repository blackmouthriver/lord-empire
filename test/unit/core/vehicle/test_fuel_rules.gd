extends GdUnitTestSuite
## Pruebas de FuelRules: consumo, costo de llenar el tanque y grúa.

const HOUR_S: float = 3600.0


func test_consumption_is_proportional_to_distance() -> void:
	assert_float(FuelRules.consumption(1.0, 0.12)).is_equal_approx(0.12, 0.000001)
	assert_float(FuelRules.consumption(10.0, 0.12)).is_equal_approx(1.2, 0.000001)
	assert_float(FuelRules.consumption(0.0, 0.12)).is_equal(0.0)


func test_burn_never_goes_below_zero() -> void:
	assert_float(FuelRules.burn(1.0, 0.4)).is_equal_approx(0.6, 0.000001)
	assert_float(FuelRules.burn(0.3, 0.4)).is_equal(0.0)


func test_refill_cost_charges_missing_liters() -> void:
	var cost: BigNumber = FuelRules.refill_cost(2.5, 6.0, 4.0)
	assert_float(cost.to_float()).is_equal_approx(14.0, 0.0001)
	assert_bool(FuelRules.refill_cost(6.0, 6.0, 4.0).is_zero()).is_true()


func test_tow_is_paid_when_money_is_enough() -> void:
	var option: FuelRules.TowOption = FuelRules.tow_option(
		BigNumber.from_float(100.0), 80.0, -INF, 0.0, 24.0 * HOUR_S
	)
	assert_int(option).is_equal(FuelRules.TowOption.PAID)


func test_tow_is_free_without_money_once_per_cooldown() -> void:
	var broke: BigNumber = BigNumber.from_float(10.0)
	var cooldown: float = 24.0 * HOUR_S
	assert_int(FuelRules.tow_option(broke, 80.0, -INF, 1000.0, cooldown)).is_equal(
		FuelRules.TowOption.FREE
	)
	(
		assert_int(FuelRules.tow_option(broke, 80.0, 1000.0, 1000.0 + cooldown - 1.0, cooldown))
		. is_equal(FuelRules.TowOption.UNAVAILABLE)
	)
	assert_int(FuelRules.tow_option(broke, 80.0, 1000.0, 1000.0 + cooldown, cooldown)).is_equal(
		FuelRules.TowOption.FREE
	)


func test_seconds_until_free_tow() -> void:
	assert_float(FuelRules.seconds_until_free_tow(1000.0, 1500.0, 2000.0)).is_equal(1500.0)
	assert_float(FuelRules.seconds_until_free_tow(-INF, 1500.0, 2000.0)).is_equal(0.0)
