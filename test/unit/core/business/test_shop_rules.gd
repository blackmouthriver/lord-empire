extends GdUnitTestSuite
## Pruebas de ShopSpec, ShopRules y ShopCatalog (HU-37): ingreso por nivel, hitos, precio de
## subir de nivel y decisión de precio.


func _spec_data() -> Dictionary:
	return {
		"id": "fruit",
		"name_key": "SHOP_FRUIT",
		"cost": 3000,
		"income_per_minute": 10,
		"level_cost": 100,
		"level_growth": 2.0,
		"unlock_stage": 1,
	}


func _rules() -> ShopRules:
	return (
		ShopRules
		. from_dict(
			{
				"milestones": [10, 25],
				"milestone_factor": 2,
				"max_level": 50,
				"price_factors": [0.5, 1.0, 1.5],
				"price_reputation": [1, 0, -1],
			}
		)
	)


func test_spec_reads_and_validates() -> void:
	var spec: ShopSpec = ShopSpec.from_dict(_spec_data())
	assert_str(spec.id).is_equal("fruit")
	assert_int(spec.unlock_stage).is_equal(1)
	var bad: Dictionary = _spec_data()
	bad["income_per_minute"] = 0
	assert_object(ShopSpec.from_dict(bad)).is_null()
	bad = _spec_data()
	bad["effect"] = "fuel"
	assert_object(ShopSpec.from_dict(bad)).is_null()
	bad["effect_value"] = 0.2
	assert_float(ShopSpec.from_dict(bad).effect_value).is_equal(0.2)


func test_spec_reads_its_map_corner() -> void:
	assert_int(ShopSpec.from_dict(_spec_data()).node).is_equal(ShopSpec.NO_NODE)
	var data: Dictionary = _spec_data()
	data["node"] = 55
	assert_int(ShopSpec.from_dict(data).node).is_equal(55)
	data["node"] = -5
	assert_object(ShopSpec.from_dict(data)).is_null()


func test_income_grows_with_level_and_milestones() -> void:
	var spec: ShopSpec = ShopSpec.from_dict(_spec_data())
	var rules: ShopRules = _rules()
	assert_float(rules.income(spec, 1, ShopRules.Price.NORMAL, 60.0)).is_equal(10.0)
	assert_float(rules.income(spec, 9, ShopRules.Price.NORMAL, 60.0)).is_equal(90.0)
	# Nivel 10: hito, el ingreso se duplica.
	assert_float(rules.income(spec, 10, ShopRules.Price.NORMAL, 60.0)).is_equal(200.0)
	assert_float(rules.milestone_multiplier(25)).is_equal(4.0)
	assert_float(rules.income(spec, 0, ShopRules.Price.NORMAL, 60.0)).is_equal(0.0)
	assert_int(rules.next_milestone(10)).is_equal(25)
	assert_int(rules.next_milestone(25)).is_equal(0)


func test_price_changes_income_and_reputation() -> void:
	var spec: ShopSpec = ShopSpec.from_dict(_spec_data())
	var rules: ShopRules = _rules()
	assert_float(rules.income(spec, 1, ShopRules.Price.LOW, 60.0)).is_equal(5.0)
	assert_float(rules.income(spec, 1, ShopRules.Price.HIGH, 60.0)).is_equal(15.0)
	assert_int(rules.reputation_delta(ShopRules.Price.LOW)).is_equal(1)
	assert_int(rules.reputation_delta(ShopRules.Price.HIGH)).is_equal(-1)


func test_upgrade_cost_grows() -> void:
	var spec: ShopSpec = ShopSpec.from_dict(_spec_data())
	assert_float(_rules().upgrade_cost(spec, 1)).is_equal(100.0)
	assert_float(_rules().upgrade_cost(spec, 3)).is_equal(400.0)


func test_bad_rules_are_rejected() -> void:
	assert_object(ShopRules.from_dict({"milestones": 3})).is_null()
	assert_object(ShopRules.from_dict({"price_factors": [1.0], "price_reputation": [0]})).is_null()
	var data: Dictionary = {"price_factors": [0.0, 1.0, 1.0], "price_reputation": [0, 0, 0]}
	assert_object(ShopRules.from_dict(data)).is_null()


func test_catalog_finds_and_validates_state() -> void:
	var other: Dictionary = _spec_data()
	other["id"] = "flowers"
	var catalog: ShopCatalog = ShopCatalog.from_list([_spec_data(), other, _spec_data(), 5])
	assert_int(catalog.shops().size()).is_equal(2)
	assert_object(catalog.find("flowers")).is_not_null()
	assert_object(catalog.find("x")).is_null()
	assert_bool(catalog.is_valid_state({"fruit": {"level": 3, "price": 2}}, 50)).is_true()
	assert_bool(catalog.is_valid_state({"fruit": {"level": 0, "price": 1}}, 50)).is_false()
	assert_bool(catalog.is_valid_state({"fruit": {"level": 3, "price": 7}}, 50)).is_false()
	assert_bool(catalog.is_valid_state({"x": {"level": 3, "price": 1}}, 50)).is_false()
	assert_bool(catalog.is_valid_state({"fruit": 3}, 50)).is_false()


func test_catalog_effect_adds_owned_shops_with_a_cap() -> void:
	var gas: Dictionary = _spec_data()
	gas["id"] = "gas"
	gas["effect"] = "fuel"
	gas["effect_value"] = 0.6
	var gas_two: Dictionary = gas.duplicate()
	gas_two["id"] = "gas_two"
	var catalog: ShopCatalog = ShopCatalog.from_list([_spec_data(), gas, gas_two])
	assert_float(catalog.effect({"gas": {}}, "fuel", 0.9)).is_equal(0.6)
	assert_float(catalog.effect({"gas": {}, "gas_two": {}}, "fuel", 0.9)).is_equal(0.9)
	assert_float(catalog.effect({}, "fuel", 0.9)).is_equal(0.0)


func _staff_rules() -> ShopRules:
	return (
		ShopRules
		. from_dict(
			{
				"milestones": [],
				"price_factors": [1.0, 1.0, 1.0],
				"price_reputation": [0, 0, 0],
				"employee_bonus": 0.5,
				"max_employees": 2,
				"supplies_ratio": 0.25,
			}
		)
	)


func test_employees_raise_income_up_to_the_cap() -> void:
	var spec: ShopSpec = ShopSpec.from_dict(_spec_data())
	var rules: ShopRules = _staff_rules()
	assert_float(rules.income(spec, 1, ShopRules.Price.NORMAL, 60.0)).is_equal(10.0)
	assert_float(rules.income(spec, 1, ShopRules.Price.NORMAL, 60.0, 1)).is_equal(15.0)
	assert_float(rules.income(spec, 1, ShopRules.Price.NORMAL, 60.0, 9)).is_equal(20.0)


func test_ledger_counts_supplies_and_staff() -> void:
	var data: Dictionary = _spec_data()
	data["employee_salary"] = 36.0
	var spec: ShopSpec = ShopSpec.from_dict(data)
	var books: ShopLedger = _staff_rules().ledger(spec, 1, ShopRules.Price.NORMAL, 2, 600.0)
	assert_float(books.income).is_equal_approx(200.0, 0.001)
	assert_float(books.supplies).is_equal_approx(50.0, 0.001)
	assert_float(books.staff).is_equal_approx(12.0, 0.001)
	books.manager = 8.0
	assert_float(books.costs()).is_equal_approx(70.0, 0.001)
	assert_float(books.net()).is_equal_approx(130.0, 0.001)
	data["employee_salary"] = -1.0
	assert_object(ShopSpec.from_dict(data)).is_null()


func test_bad_staff_rules_are_rejected() -> void:
	var data: Dictionary = {
		"price_factors": [1.0, 1.0, 1.0], "price_reputation": [0, 0, 0], "supplies_ratio": 1.0
	}
	assert_object(ShopRules.from_dict(data)).is_null()
	data["supplies_ratio"] = 0.1
	data["max_employees"] = -1
	assert_object(ShopRules.from_dict(data)).is_null()


func test_catalog_validates_employees() -> void:
	var catalog: ShopCatalog = ShopCatalog.from_list([_spec_data()])
	var state: Dictionary = {"fruit": {"level": 3, "price": 1, "employees": 2}}
	assert_bool(catalog.is_valid_state(state, 50, 2)).is_true()
	assert_bool(catalog.is_valid_state(state, 50, 1)).is_false()
	state["fruit"]["employees"] = 1.5
	assert_bool(catalog.is_valid_state(state, 50, 5)).is_false()


func test_spec_reads_several_effects() -> void:
	var data: Dictionary = _spec_data()
	data["effects"] = {"orders": 0.15, "dispatch": 0.1}
	var spec: ShopSpec = ShopSpec.from_dict(data)
	assert_float(spec.effects["orders"]).is_equal(0.15)
	var catalog: ShopCatalog = ShopCatalog.from_list([data])
	assert_float(catalog.effect({"fruit": {}}, "dispatch", 0.9)).is_equal(0.1)
	data["effects"] = {"orders": 1.5}
	assert_object(ShopSpec.from_dict(data)).is_null()
	data["effects"] = "orders"
	assert_object(ShopSpec.from_dict(data)).is_null()


func test_spec_reads_its_peak_hours() -> void:
	assert_str(ShopSpec.from_dict(_spec_data()).peak).is_empty()
	var data: Dictionary = _spec_data()
	data["peak"] = "morning"
	assert_str(ShopSpec.from_dict(data).peak).is_equal("morning")


func test_demand_and_rent_change_the_books() -> void:
	var data: Dictionary = {
		"milestones": [],
		"price_factors": [0.5, 1.0, 1.5],
		"price_reputation": [1, 0, -1],
		"supplies_ratio": 0.2,
		"rent_ratio_per_hour": 0.01,
	}
	var rules: ShopRules = ShopRules.from_dict(data)
	var spec: ShopSpec = ShopSpec.from_dict(_spec_data())
	var normal: ShopLedger = rules.ledger(spec, 1, ShopRules.Price.NORMAL, 0, 3600.0)
	var busy: ShopLedger = rules.ledger(spec, 1, ShopRules.Price.NORMAL, 0, 3600.0, 1.5)
	assert_float(normal.income).is_equal(600.0)
	assert_float(busy.income).is_equal(900.0)
	assert_float(normal.rent).is_equal(30.0)
	assert_float(normal.net()).is_equal(600.0 - 120.0 - 30.0)
	assert_float(rules.rent_per_hour(spec)).is_equal(30.0)
	assert_float(rules.payback_hours(spec)).is_equal_approx(3000.0 / 450.0, 0.001)
	data["rent_ratio_per_hour"] = -1
	assert_object(ShopRules.from_dict(data)).is_null()


func test_a_shop_that_loses_money_never_pays_back() -> void:
	var data: Dictionary = {
		"milestones": [],
		"price_factors": [0.5, 1.0, 1.5],
		"price_reputation": [1, 0, -1],
		"rent_ratio_per_hour": 1.0,
	}
	var rules: ShopRules = ShopRules.from_dict(data)
	assert_float(rules.payback_hours(ShopSpec.from_dict(_spec_data()))).is_equal(INF)
