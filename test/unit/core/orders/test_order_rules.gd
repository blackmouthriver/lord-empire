extends GdUnitTestSuite
## Pruebas de OrderRules: lectura de la configuración y cálculo de pago y tiempo límite.


func _rules() -> OrderRules:
	return (
		OrderRules
		. from_dict(
			{
				"base_pay": 20,
				"pay_per_unit": 8,
				"spawn_interval_s": 8,
				"max_visible": 4,
				"expire_s": 30,
				"time_limit_base_s": 10,
				"time_limit_per_unit_s": 2.5,
			}
		)
	)


func test_reads_values_from_config() -> void:
	var rules: OrderRules = _rules()
	assert_float(rules.spawn_interval_s).is_equal(8.0)
	assert_int(rules.max_visible).is_equal(4)
	assert_float(rules.expire_s).is_equal(30.0)


func test_pay_is_base_plus_distance_times_rate() -> void:
	assert_float(_rules().pay_for(6).to_float()).is_equal_approx(68.0, 0.0001)
	assert_float(_rules().pay_for(1).to_float()).is_equal_approx(28.0, 0.0001)


func test_time_limit_grows_with_distance() -> void:
	assert_float(_rules().time_limit_for(6)).is_equal(25.0)
