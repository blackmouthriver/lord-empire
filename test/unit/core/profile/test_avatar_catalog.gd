extends GdUnitTestSuite
## Pruebas de AvatarCatalog (HU-81): avatares de hombre y mujer, colores y el de siempre.


func _data() -> Dictionary:
	return {
		"default": "man_1",
		"list":
		[
			{
				"id": "man_1",
				"name_key": "AVATAR_MAN_1",
				"female": false,
				"skin": "#c68c5a",
				"hair": "#2b1a10",
				"hair_style": "cap",
				"jacket": "#2f4a7a",
				"shirt": "#1f1f22",
				"pants": "#c9b27c",
			},
			{
				"id": "woman_1",
				"female": true,
				"skin": "#b97a50",
				"hair": "#3a2216",
				"hair_style": "ponytail",
				"jacket": "#d4498f",
				"shirt": "#f5f0e6",
				"pants": "#34466e",
			},
		],
	}


func test_reads_looks_with_colors() -> void:
	var catalog: AvatarCatalog = AvatarCatalog.from_dict(_data())
	assert_int(catalog.looks().size()).is_equal(2)
	var woman: AvatarCatalog.Look = catalog.find("woman_1")
	assert_bool(woman.female).is_true()
	assert_str(woman.hair_style).is_equal("ponytail")
	assert_that(woman.jacket).is_equal(Color.html("#d4498f"))
	assert_object(catalog.find("nope")).is_null()


func test_unknown_id_falls_back_to_default() -> void:
	var catalog: AvatarCatalog = AvatarCatalog.from_dict(_data())
	assert_str(catalog.default_id()).is_equal("man_1")
	assert_str(catalog.look_or_default("").id).is_equal("man_1")
	assert_str(catalog.look_or_default("woman_1").id).is_equal("woman_1")


func test_bad_data_is_rejected() -> void:
	var data: Dictionary = _data()
	data["list"][1]["hair_style"] = "mohawk"
	assert_object(AvatarCatalog.from_dict(data)).is_null()
	data = _data()
	data["list"][1]["skin"] = "azul"
	assert_object(AvatarCatalog.from_dict(data)).is_null()
	data = _data()
	data["list"][1]["id"] = "man_1"
	assert_object(AvatarCatalog.from_dict(data)).is_null()
	assert_object(AvatarCatalog.from_dict({"list": []})).is_null()
	data = _data()
	data["default"] = "x"
	assert_str(AvatarCatalog.from_dict(data).default_id()).is_equal("man_1")
