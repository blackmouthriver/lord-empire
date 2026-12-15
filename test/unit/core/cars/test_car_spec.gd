extends GdUnitTestSuite
## Pruebas de CarSpec: lectura desde config y velocidad relativa.


func _data() -> Dictionary:
	return {
		"id": "compact",
		"name_key": "CAR_COMPACT",
		"entry_fee": 30,
		"rent_per_minute": 10,
		"seconds_per_unit": 1.5,
		"tank_liters": 6,
		"fuel_per_unit": 0.12,
		"wear_per_trip": 0.02,
	}


func test_reads_a_model() -> void:
	var spec: CarSpec = CarSpec.from_dict(_data())
	assert_str(spec.id).is_equal("compact")
	assert_float(spec.entry_fee).is_equal(30.0)
	assert_float(spec.tank_liters).is_equal(6.0)
	assert_bool(spec.is_valid()).is_true()


func test_missing_or_bad_data_gives_null() -> void:
	var data: Dictionary = _data()
	data.erase("tank_liters")
	assert_object(CarSpec.from_dict(data)).is_null()
	data = _data()
	data["seconds_per_unit"] = 0
	assert_object(CarSpec.from_dict(data)).is_null()
	data = _data()
	data["id"] = 5
	assert_object(CarSpec.from_dict(data)).is_null()


func test_speed_ratio() -> void:
	var spec: CarSpec = CarSpec.from_dict(_data())
	assert_float(spec.speed_ratio(1.5)).is_equal(1.0)
	spec.seconds_per_unit = 1.25
	assert_float(spec.speed_ratio(1.5)).is_equal(1.2)


func test_copy_is_independent() -> void:
	var spec: CarSpec = CarSpec.new()
	spec.id = "own"
	spec.tank_liters = 6.0
	var other: CarSpec = spec.copy()
	other.tank_liters = 9.0
	assert_str(other.id).is_equal("own")
	assert_float(spec.tank_liters).is_equal(6.0)
