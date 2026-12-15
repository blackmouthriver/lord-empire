extends GdUnitTestSuite
## Pruebas de Chapter: cuándo toca cada momento y cuánto quita una caída.


func _data() -> Dictionary:
	var panels: Array = [{"text_key": "A", "color": "#000000"}]
	return {
		"id": "c1",
		"title_key": "T",
		"unlock_level": 3,
		"beats":
		[
			{"after_trips": 0, "panels": panels},
			{"after_trips": 5, "loss_fraction": 0.2, "panels": panels},
		],
	}


func test_reads_chapter() -> void:
	var chapter: Chapter = Chapter.from_dict(_data(), 4)
	assert_str(chapter.id).is_equal("c1")
	assert_int(chapter.unlock_level).is_equal(3)
	assert_int(chapter.size()).is_equal(2)


func test_bad_chapter_is_rejected() -> void:
	var data: Dictionary = _data()
	data["beats"] = []
	assert_object(Chapter.from_dict(data, 4)).is_null()
	data = _data()
	data.erase("title_key")
	assert_object(Chapter.from_dict(data, 4)).is_null()
	data = _data()
	data["beats"][1]["panels"] = []
	assert_object(Chapter.from_dict(data, 4)).is_null()


func test_beat_is_due_by_level_and_trips() -> void:
	var chapter: Chapter = Chapter.from_dict(_data(), 4)
	assert_bool(chapter.is_due(0, 0, 2)).is_false()
	assert_bool(chapter.is_due(0, 0, 3)).is_true()
	assert_bool(chapter.is_due(1, 4, 3)).is_false()
	assert_bool(chapter.is_due(1, 5, 3)).is_true()
	assert_bool(chapter.is_due(2, 99, 9)).is_false()


func test_fall_never_takes_more_than_the_cap() -> void:
	assert_float(Chapter.loss(1000.0, 0.2, 0.3)).is_equal(200.0)
	assert_float(Chapter.loss(1000.0, 0.9, 0.3)).is_equal(300.0)
	assert_float(Chapter.loss(0.0, 0.2, 0.3)).is_equal(0.0)
	assert_float(Chapter.loss(-50.0, 0.2, 0.3)).is_equal(0.0)


func test_duel_is_read_and_pending_after_the_beats() -> void:
	var data: Dictionary = _data()
	data["duel"] = {
		"after_trips": 3,
		"pay_factor": 3.0,
		"money": 100,
		"panels": [{"text_key": "W", "color": "#000000"}],
	}
	var chapter: Chapter = Chapter.from_dict(data, 4)
	assert_bool(chapter.is_duel_pending(2)).is_true()
	assert_bool(chapter.is_duel_pending(1)).is_false()
	data["duel"]["money"] = 0
	assert_object(Chapter.from_dict(data, 4)).is_null()
	assert_bool(Chapter.from_dict(_data(), 4).is_duel_pending(2)).is_false()
