extends GdUnitTestSuite
## Pruebas de Career: etapa (título, vivienda, carro) según el nivel.

const STAGE_LEVELS: Array[int] = [1, 5, 15, 30, 50, 80]


func test_level_one_is_first_stage() -> void:
	assert_int(Career.stage_for(1, STAGE_LEVELS)).is_equal(0)
	assert_int(Career.stage_for(4, STAGE_LEVELS)).is_equal(0)


func test_level_five_is_second_stage() -> void:
	assert_int(Career.stage_for(5, STAGE_LEVELS)).is_equal(1)
	assert_int(Career.stage_for(14, STAGE_LEVELS)).is_equal(1)


func test_highest_stage_is_lord() -> void:
	assert_int(Career.stage_for(80, STAGE_LEVELS)).is_equal(5)
	assert_int(Career.stage_for(500, STAGE_LEVELS)).is_equal(5)


func test_look_changes_at_second_look_level() -> void:
	assert_int(Career.look_for(4, 5)).is_equal(0)
	assert_int(Career.look_for(5, 5)).is_equal(1)
