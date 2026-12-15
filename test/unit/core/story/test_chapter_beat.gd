extends GdUnitTestSuite
## Pruebas de ChapterBeat: un momento de un capítulo con su caída o premio.


func _panels() -> Array:
	return [{"text_key": "A", "color": "#000000"}]


func test_reads_fall_and_reward() -> void:
	var fall: ChapterBeat = ChapterBeat.from_dict(
		{"after_trips": 5, "loss_fraction": 0.2, "panels": _panels()}, 4
	)
	assert_int(fall.after_trips).is_equal(5)
	assert_bool(fall.is_fall()).is_true()
	assert_bool(fall.reward.is_empty()).is_true()
	var prize: ChapterBeat = ChapterBeat.from_dict(
		{"money": 600, "gold": 5, "panels": _panels()}, 4
	)
	assert_bool(prize.is_fall()).is_false()
	assert_float(prize.reward.money).is_equal(600.0)
	assert_int(prize.reward.gold).is_equal(5)


func test_bad_data_is_rejected() -> void:
	assert_object(ChapterBeat.from_dict({"panels": []}, 4)).is_null()
	assert_object(ChapterBeat.from_dict({"after_trips": -1, "panels": _panels()}, 4)).is_null()
	assert_object(ChapterBeat.from_dict({"loss_fraction": 1.5, "panels": _panels()}, 4)).is_null()
	assert_object(ChapterBeat.from_dict({"money": "x", "panels": _panels()}, 4)).is_null()
