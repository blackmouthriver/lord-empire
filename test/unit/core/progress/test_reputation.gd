extends GdUnitTestSuite
## Pruebas de Reputation: sube y baja sin salir de los límites.


func test_changes_by_delta() -> void:
	assert_int(Reputation.apply(50, -1, 0, 100)).is_equal(49)
	assert_int(Reputation.apply(50, 1, 0, 100)).is_equal(51)


func test_never_below_minimum() -> void:
	assert_int(Reputation.apply(0, -1, 0, 100)).is_equal(0)


func test_never_above_maximum() -> void:
	assert_int(Reputation.apply(100, 1, 0, 100)).is_equal(100)
