extends GdUnitTestSuite
## Pruebas de RivalRules: taxis del rival según la etapa del jugador.


func test_taxis_grow_with_stage() -> void:
	var by_stage: Array[int] = [1, 1, 2, 3]
	assert_int(RivalRules.taxis_for_stage(0, by_stage)).is_equal(1)
	assert_int(RivalRules.taxis_for_stage(2, by_stage)).is_equal(2)
	assert_int(RivalRules.taxis_for_stage(9, by_stage)).is_equal(3)
	assert_int(RivalRules.taxis_for_stage(-1, by_stage)).is_equal(1)


func test_no_list_no_taxis() -> void:
	var empty: Array[int] = []
	assert_int(RivalRules.taxis_for_stage(2, empty)).is_equal(0)
	var negative: Array[int] = [-2]
	assert_int(RivalRules.taxis_for_stage(0, negative)).is_equal(0)
