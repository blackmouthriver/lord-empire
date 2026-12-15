extends GdUnitTestSuite
## Pruebas de PrestigeRules: valor de la empresa, Influencia al vender o delegar e ingreso.


func _rules() -> PrestigeRules:
	return (
		PrestigeRules
		. from_dict(
			{
				"car_value": 2000,
				"shop_level_value": 1500,
				"district_value": 3000,
				"hq_level_value": 5000,
				"value_unit": 1000,
				"sale_factor": 10,
				"delegate_share": 0.4,
				"delegate_income_rate": 0.0005,
			}
		)
	)


func test_company_value_adds_every_asset() -> void:
	# 10.000 + 3×2.000 + 4×1.500 + 2×3.000 + 1×5.000 = 33.000
	assert_float(_rules().company_value(10000.0, 3, 4, 2, 1)).is_equal(33000.0)


func test_company_value_ignores_negative_numbers() -> void:
	assert_float(_rules().company_value(-500.0, -1, 0, 0, 0)).is_equal(0.0)


func test_sale_influence_grows_with_the_square_root() -> void:
	# 10 × raíz(100.000 / 1.000) = 100; cuatro veces el valor da el doble.
	assert_int(_rules().sale_influence(100000.0)).is_equal(100)
	assert_int(_rules().sale_influence(400000.0)).is_equal(200)


func test_delegate_gives_a_share_of_the_sale() -> void:
	assert_int(_rules().delegate_influence(100000.0)).is_equal(40)


func test_delegate_income_is_a_fraction_of_the_value() -> void:
	assert_float(_rules().delegate_income(100000.0)).is_equal_approx(50.0, 0.0001)


func test_bad_config_is_clamped() -> void:
	var rules: PrestigeRules = PrestigeRules.from_dict({"value_unit": 0, "delegate_share": 3})
	assert_float(rules.value_unit).is_equal(1.0)
	assert_float(rules.delegate_share).is_equal(1.0)
	assert_int(rules.sale_influence(5000.0)).is_equal(0)
