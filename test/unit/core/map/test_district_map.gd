extends GdUnitTestSuite
## Pruebas de District y DistrictMap (HU-34): cada esquina pertenece a un barrio.


func _data() -> Dictionary:
	return {
		"districts":
		[
			{"id": "norte", "name_key": "N", "color": "#ff0000", "from": [0, 0], "to": [2, 0]},
			{"id": "sur", "name_key": "S", "color": "#00ff00", "from": [0, 1], "to": [2, 1]},
		]
	}


func test_every_corner_belongs_to_one_district() -> void:
	var map: DistrictMap = DistrictMap.from_dict(_data(), 3, 2)
	assert_array(map.errors()).is_empty()
	assert_int(map.size()).is_equal(2)
	assert_str(map.district_at(Vector2i(2, 0)).id).is_equal("norte")
	assert_str(map.district_at(Vector2i(1, 1)).id).is_equal("sur")
	assert_int(map.index_at(Vector2i(3, 0))).is_equal(DistrictMap.NO_DISTRICT)
	assert_object(map.district(5)).is_null()
	assert_int(map.index_of("sur")).is_equal(1)
	assert_int(map.index_of("este")).is_equal(DistrictMap.NO_DISTRICT)


func test_errors_report_missing_overlap_and_outside() -> void:
	var data: Dictionary = _data()
	data["districts"][1]["to"] = [1, 1]
	assert_array(DistrictMap.from_dict(data, 3, 2).errors()).contains(["esquina sin barrio: 2,1"])
	data = _data()
	data["districts"][1]["from"] = [0, 0]
	assert_array(DistrictMap.from_dict(data, 3, 2).errors()).contains(
		["esquina en dos barrios: 0,0"]
	)
	data = _data()
	data["districts"][1]["to"] = [2, 4]
	assert_array(DistrictMap.from_dict(data, 3, 2).errors()).contains(
		["barrio fuera del mapa: sur"]
	)


func test_invalid_and_repeated_districts_are_errors() -> void:
	var data: Dictionary = _data()
	data["districts"].append({"id": "x", "name_key": "X", "from": [2, 2], "to": [0, 0]})
	data["districts"].append(data["districts"][0].duplicate())
	var errors: Array[String] = DistrictMap.from_dict(data, 3, 2).errors()
	assert_array(errors).contains(["barrio con datos inválidos", "barrio repetido: norte"])


func test_district_reads_color_contains_and_center() -> void:
	var district: District = District.from_dict(_data()["districts"][0])
	assert_that(district.color).is_equal(Color("#ff0000"))
	assert_bool(district.contains(Vector2i(1, 0))).is_true()
	assert_bool(district.contains(Vector2i(1, 1))).is_false()
	assert_that(district.center()).is_equal(Vector2(1.0, 0.0))
	assert_object(District.from_dict({"id": "a", "name_key": "A", "from": [0]})).is_null()
