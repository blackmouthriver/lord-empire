extends GdUnitTestSuite
## Integración: el gestor Progress da experiencia por viaje, sube de nivel y cambia de etapa.

var _level_ups: Array[Array] = []


func before_test() -> void:
	Progress.start()
	_level_ups.clear()
	EventBus.leveled_up.connect(_on_level_up)


func after_test() -> void:
	EventBus.leveled_up.disconnect(_on_level_up)
	Progress.start()


func test_completed_trip_gives_xp() -> void:
	var order: Order = Order.new(1, 0, 1, 1)
	order.pay = BigNumber.from_float(10.0)
	EventBus.trip_completed.emit(Trip.new(order, 0.0), true)
	assert_float(GameState.xp).is_equal(Config.get_float("xp", "per_trip"))


func test_first_title_is_rookie() -> void:
	assert_int(Progress.stage()).is_equal(0)
	assert_str(Progress.stage_text("TITLE")).is_equal(tr("STAGE_TITLE_1"))
	assert_int(Progress.look()).is_equal(0)


func test_reaching_level_five_changes_title_and_look() -> void:
	# 100 + 125 + 156.25 + 195.3125 = 576.5625 para llegar al nivel 5.
	Progress.add_xp(577.0)
	assert_int(GameState.level).is_equal(5)
	assert_int(Progress.stage()).is_equal(1)
	assert_int(Progress.look()).is_equal(1)
	assert_int(_level_ups.size()).is_equal(1)
	assert_array(_level_ups[0]).contains_exactly([5, true])


func test_level_up_without_new_stage() -> void:
	Progress.add_xp(100.0)
	assert_array(_level_ups[0]).contains_exactly([2, false])


func _on_level_up(new_level: int, new_stage: bool) -> void:
	_level_ups.append([new_level, new_stage])


func test_each_title_brings_its_own_outfit() -> void:
	var stage_levels: Array[int] = Config.get_int_array("career", "stage_levels")
	for i: int in stage_levels.size():
		Progress.restore(stage_levels[i], 0.0)
		assert_int(Progress.look()).is_equal(i)
		if stage_levels[i] > 1:
			Progress.restore(stage_levels[i] - 1, 0.0)
			assert_int(Progress.look()).is_equal(i - 1)
