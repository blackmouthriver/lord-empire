extends GdUnitTestSuite
## Pruebas de CarMaintenance (HU-53): piezas que se gastan, velocidad y riesgo de daño.


func _data() -> Dictionary:
	return {
		"repair_cost": 500,
		"worn_out_chance": 0.2,
		"parts":
		[
			{
				"id": "engine",
				"name_key": "PART_ENGINE",
				"wear_per_trip": 0.25,
				"cost": 800,
				"effect": "speed",
				"weight": 0.4
			},
			{
				"id": "brakes",
				"name_key": "PART_BRAKES",
				"wear_per_trip": 0.5,
				"cost": 400,
				"effect": "breakdown",
				"weight": 0.2
			},
		],
	}


func test_reads_parts_and_prices() -> void:
	var rules: CarMaintenance = CarMaintenance.from_dict(_data())
	assert_array(rules.part_ids()).contains_exactly(["engine", "brakes"])
	assert_str(rules.name_key("brakes")).is_equal("PART_BRAKES")
	assert_str(rules.name_key("x")).is_empty()
	assert_float(rules.part_cost("engine")).is_equal(800.0)
	assert_float(rules.part_cost("x")).is_equal(0.0)
	assert_float(rules.repair_cost).is_equal(500.0)
	assert_bool(rules.is_valid()).is_true()
	assert_float(rules.new_wears()["engine"]).is_equal(0.0)


func test_trips_wear_parts_and_slow_the_cab() -> void:
	var rules: CarMaintenance = CarMaintenance.from_dict(_data())
	var wears: Dictionary[String, float] = rules.after_trip(rules.new_wears(), 1.0)
	assert_float(wears["engine"]).is_equal(0.25)
	assert_float(rules.speed_factor(wears)).is_equal_approx(0.9, 0.0001)
	var half: Dictionary[String, float] = rules.after_trip(rules.new_wears(), 0.5)
	assert_float(half["brakes"]).is_equal(0.25)
	for i: int in 9:
		wears = rules.after_trip(wears, 1.0)
	assert_float(wears["engine"]).is_equal(1.0)


func test_worn_brakes_and_worn_out_parts_raise_breakdown_chance() -> void:
	var rules: CarMaintenance = CarMaintenance.from_dict(_data())
	assert_float(rules.breakdown_chance(rules.new_wears())).is_equal(0.0)
	var wears: Dictionary[String, float] = {"engine": 0.0, "brakes": 0.5}
	assert_float(rules.breakdown_chance(wears)).is_equal_approx(0.1, 0.0001)
	wears = {"engine": 1.0, "brakes": 1.0}
	assert_float(rules.breakdown_chance(wears)).is_equal_approx(0.6, 0.0001)


func test_bad_rules_and_saved_wears_are_rejected() -> void:
	var data: Dictionary = _data()
	data["parts"][0]["effect"] = "magic"
	assert_object(CarMaintenance.from_dict(data)).is_null()
	data = _data()
	data["parts"] = []
	assert_object(CarMaintenance.from_dict(data)).is_null()
	data = _data()
	data.erase("repair_cost")
	assert_object(CarMaintenance.from_dict(data)).is_null()
	var rules: CarMaintenance = CarMaintenance.from_dict(_data())
	assert_bool(rules.is_valid_wears({"engine": 0.5})).is_true()
	assert_bool(rules.is_valid_wears({"engine": 1.5})).is_false()
	assert_bool(rules.is_valid_wears({"wings": 0.1})).is_false()
