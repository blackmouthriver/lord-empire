extends GdUnitTestSuite
## Pruebas de Leveling: umbrales, experiencia que sobra y varios niveles de una vez.

const BASE: float = 100.0
const GROWTH: float = 1.25


func test_xp_to_next_grows_each_level() -> void:
	assert_float(Leveling.xp_to_next(1, BASE, GROWTH)).is_equal(100.0)
	assert_float(Leveling.xp_to_next(2, BASE, GROWTH)).is_equal(125.0)
	assert_float(Leveling.xp_to_next(3, BASE, GROWTH)).is_equal_approx(156.25, 0.0001)


func test_below_threshold_stays_on_level() -> void:
	var result: LevelResult = Leveling.add_xp(1, 0.0, 90.0, BASE, GROWTH)
	assert_int(result.level).is_equal(1)
	assert_float(result.xp).is_equal(90.0)
	assert_int(result.levels_gained).is_equal(0)


func test_reaching_threshold_levels_up_and_keeps_the_rest() -> void:
	var result: LevelResult = Leveling.add_xp(1, 95.0, 10.0, BASE, GROWTH)
	assert_int(result.level).is_equal(2)
	assert_float(result.xp).is_equal_approx(5.0, 0.0001)
	assert_int(result.levels_gained).is_equal(1)


func test_several_levels_at_once() -> void:
	# 100 + 125 + 156.25 = 381.25 para llegar al nivel 4.
	var result: LevelResult = Leveling.add_xp(1, 0.0, 400.0, BASE, GROWTH)
	assert_int(result.level).is_equal(4)
	assert_float(result.xp).is_equal_approx(18.75, 0.0001)
	assert_int(result.levels_gained).is_equal(3)


func test_progress_ratio() -> void:
	assert_float(Leveling.progress_ratio(2, 62.5, BASE, GROWTH)).is_equal_approx(0.5, 0.0001)
