extends GdUnitTestSuite
## Pruebas de RentalSpec (HU-40).


func _data() -> Dictionary:
	return {
		"id": "loft",
		"name_key": "PROPERTY_LOFT",
		"node": 44,
		"cost": 25000,
		"rent_per_day": 600,
		"services_per_day": 120,
	}


func test_reads_a_property() -> void:
	var spec: RentalSpec = RentalSpec.from_dict(_data())
	assert_str(spec.id).is_equal("loft")
	assert_int(spec.node).is_equal(44)
	assert_float(spec.rent_per_day).is_equal(600.0)


func test_rejects_bad_properties() -> void:
	var bad: Dictionary = _data()
	bad["cost"] = -1
	assert_object(RentalSpec.from_dict(bad)).is_null()
	bad = _data()
	bad.erase("id")
	assert_object(RentalSpec.from_dict(bad)).is_null()


func test_list_from_config() -> void:
	assert_int(RentalSpec.list_from([_data(), _data()]).size()).is_equal(2)
	assert_array(RentalSpec.list_from([_data(), 3])).is_empty()
	assert_array(RentalSpec.list_from("nada")).is_empty()
	var real: Array[RentalSpec] = RentalSpec.list_from(Config.get_section("properties")["list"])
	assert_int(real.size()).is_equal(3)
	for spec: RentalSpec in real:
		assert_bool(World.city_graph.has_node(spec.node)).is_true()
