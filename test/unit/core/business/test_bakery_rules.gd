extends GdUnitTestSuite
## Pruebas de BakeryRules: lo que deja la panadería y cómo se reparte con el préstamo.


func _data() -> Dictionary:
	return {
		"income_per_minute": 30,
		"pay_every_s": 60,
		"insurance_cost": 800,
		"loan_repay": 1500,
		"loan_share": 0.5,
	}


func test_reads_rules() -> void:
	var rules: BakeryRules = BakeryRules.from_dict(_data())
	assert_float(rules.insurance_cost).is_equal(800.0)
	assert_float(rules.loan_share).is_equal(0.5)


func test_bad_rules_are_rejected() -> void:
	var data: Dictionary = _data()
	data["loan_share"] = 1.5
	assert_object(BakeryRules.from_dict(data)).is_null()
	data = _data()
	data.erase("income_per_minute")
	assert_object(BakeryRules.from_dict(data)).is_null()
	data = _data()
	data["income_per_minute"] = 0
	assert_object(BakeryRules.from_dict(data)).is_null()


func test_income_per_minute() -> void:
	var rules: BakeryRules = BakeryRules.from_dict(_data())
	assert_float(rules.income(60.0)).is_equal(30.0)
	assert_float(rules.income(30.0)).is_equal(15.0)
	assert_float(rules.income(-5.0)).is_equal(0.0)


func test_loan_takes_a_share_until_paid() -> void:
	assert_array(BakeryRules.split(30.0, 1500.0, 0.5)).is_equal([15.0, 15.0])
	assert_array(BakeryRules.split(30.0, 10.0, 0.5)).is_equal([20.0, 10.0])
	assert_array(BakeryRules.split(30.0, 0.0, 0.5)).is_equal([30.0, 0.0])
