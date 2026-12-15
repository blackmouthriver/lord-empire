extends GdUnitTestSuite
## Pruebas de HomeSpec: leer una vivienda de config.


func _data() -> Dictionary:
	return {"id": "room", "name_key": "R", "node": 66, "rent_per_day": 40, "buy_cost": 0}


func test_from_dict_reads_a_home() -> void:
	var home: HomeSpec = HomeSpec.from_dict(_data())
	assert_object(home).is_not_null()
	assert_int(home.node).is_equal(66)
	assert_bool(home.is_for_rent()).is_true()
	assert_bool(home.is_for_sale()).is_false()


func test_from_dict_rejects_bad_data() -> void:
	var data: Dictionary = _data()
	data["node"] = "esquina"
	assert_object(HomeSpec.from_dict(data)).is_null()
	data = _data()
	data["rent_per_day"] = 0
	# Ni se alquila ni se vende: no sirve.
	assert_object(HomeSpec.from_dict(data)).is_null()


func test_is_valid_rejects_negatives() -> void:
	var home: HomeSpec = HomeSpec.from_dict(_data())
	assert_bool(home.is_valid()).is_true()
	home.buy_cost = -1.0
	assert_bool(home.is_valid()).is_false()


func test_is_for_rent_and_sale() -> void:
	var home: HomeSpec = HomeSpec.from_dict(_data())
	home.rent_per_day = 0.0
	home.buy_cost = 500.0
	assert_bool(home.is_for_rent()).is_false()
	assert_bool(home.is_for_sale()).is_true()
