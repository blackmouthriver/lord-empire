extends GdUnitTestSuite
## Pruebas de CompanyFounding (HU-79): nombre, logo y día de la empresa del jugador.


func test_clean_name_trims_and_checks_length() -> void:
	assert_str(CompanyFounding.clean_name("  Taxis   Rivas ", 3, 22)).is_equal("Taxis Rivas")
	assert_str(CompanyFounding.clean_name(" ab ", 3, 22)).is_empty()
	assert_str(CompanyFounding.clean_name("x".repeat(30), 3, 22)).is_empty()


func test_found_once_with_a_valid_logo() -> void:
	var founding: CompanyFounding = CompanyFounding.new()
	assert_bool(founding.is_founded()).is_false()
	assert_bool(founding.found("Taxis Rivas", 9, 6, 20803, 3, 22)).is_false()
	assert_bool(founding.found("No", 1, 6, 20803, 3, 22)).is_false()
	assert_bool(founding.found("Taxis Rivas", 2, 6, 20803, 3, 22)).is_true()
	assert_bool(founding.is_founded()).is_true()
	assert_int(founding.logo).is_equal(2)
	assert_int(founding.founded_day).is_equal(20803)
	assert_bool(founding.found("Otra", 1, 6, 20804, 3, 22)).is_false()
	assert_str(founding.company_name).is_equal("Taxis Rivas")


func test_save_round_trip() -> void:
	var founding: CompanyFounding = CompanyFounding.new()
	founding.found("Águila Dorada", 4, 6, 20803, 3, 22)
	var back: CompanyFounding = CompanyFounding.from_dict(founding.to_dict())
	assert_str(back.company_name).is_equal("Águila Dorada")
	assert_int(back.logo).is_equal(4)
	assert_int(back.founded_day).is_equal(20803)
	var empty: CompanyFounding = CompanyFounding.from_dict(CompanyFounding.new().to_dict())
	assert_bool(empty.is_founded()).is_false()
	assert_object(CompanyFounding.from_dict({"name": 3, "logo": 0, "day": 1})).is_null()
	assert_object(CompanyFounding.from_dict({"name": "A", "logo": -1, "day": 1})).is_null()
