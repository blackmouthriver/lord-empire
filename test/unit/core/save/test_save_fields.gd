extends GdUnitTestSuite
## Pruebas de SaveFields: números seguros del guardado.


func test_numbers() -> void:
	var keys: Array[String] = ["a", "b"]
	assert_dict(SaveFields.numbers({"a": 1, "b": 2.5}, keys)).is_equal({"a": 1.0, "b": 2.5})
	assert_dict(SaveFields.numbers({"a": 1}, keys)).is_empty()
	assert_dict(SaveFields.numbers({"a": 1, "b": "2"}, keys)).is_empty()


func test_is_number() -> void:
	assert_bool(SaveFields.is_number(3)).is_true()
	assert_bool(SaveFields.is_number(2.5)).is_true()
	assert_bool(SaveFields.is_number(INF)).is_false()
	assert_bool(SaveFields.is_number(NAN)).is_false()
	assert_bool(SaveFields.is_number("3")).is_false()
