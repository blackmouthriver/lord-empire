extends GdUnitTestSuite
## Pruebas de District y DistrictMap (HU-34, HU-74): cada punto es del barrio más cercano.


func _data() -> Dictionary:
	return {
		"districts":
		[
			{"id": "norte", "name_key": "N", "color": "#ff0000", "center": [100, 0]},
			{"id": "sur", "name_key": "S", "color": "#00ff00", "center": [100, 200]},
		]
	}


func test_every_point_belongs_to_the_closest_district() -> void:
	var map: DistrictMap = DistrictMap.from_dict(_data())
	assert_array(map.errors()).is_empty()
	assert_int(map.size()).is_equal(2)
	assert_str(map.district_at(Vector2(0, 40)).id).is_equal("norte")
	assert_str(map.district_at(Vector2(300, 150)).id).is_equal("sur")
	assert_object(map.district(5)).is_null()
	assert_int(map.index_of("sur")).is_equal(1)
	assert_int(map.index_of("este")).is_equal(DistrictMap.NO_DISTRICT)


func test_invalid_repeated_and_empty_are_errors() -> void:
	var data: Dictionary = _data()
	data["districts"].append({"id": "x", "name_key": "X"})
	data["districts"].append(data["districts"][0].duplicate())
	var errors: Array[String] = DistrictMap.from_dict(data).errors()
	assert_array(errors).contains(["barrio con datos inválidos", "barrio repetido: norte"])
	var empty: DistrictMap = DistrictMap.from_dict({})
	assert_array(empty.errors()).contains(["sin barrios"])
	assert_int(empty.index_at(Vector2.ZERO)).is_equal(DistrictMap.NO_DISTRICT)


func test_district_reads_color_and_center() -> void:
	var district: District = District.from_dict(_data()["districts"][0])
	assert_that(district.center).is_equal(Vector2(100, 0))
	assert_that(district.color).is_equal(Color("#ff0000"))
