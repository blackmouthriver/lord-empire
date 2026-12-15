extends GdUnitTestSuite
## Pruebas de StorySequence: viñetas desde datos, tope y avance.

const MAX: int = 8


func _data(count: int) -> Dictionary:
	var panels: Array = []
	for i: int in count:
		panels.append({"text_key": "P%d" % i, "color": "#101010"})
	return {"panels": panels}


func test_from_dict_reads_the_panels_in_order() -> void:
	var sequence: StorySequence = StorySequence.from_dict(_data(3), MAX)
	assert_int(sequence.size()).is_equal(3)
	assert_str(sequence.panel(0).text_key).is_equal("P0")
	assert_str(sequence.panel(2).text_key).is_equal("P2")
	assert_object(sequence.panel(3)).is_null()
	assert_object(sequence.panel(-1)).is_null()


func test_from_dict_rejects_empty_too_long_or_bad() -> void:
	assert_object(StorySequence.from_dict(_data(0), MAX)).is_null()
	assert_object(StorySequence.from_dict(_data(MAX + 1), MAX)).is_null()
	assert_object(StorySequence.from_dict({"panels": ["x"]}, MAX)).is_null()
	assert_object(StorySequence.from_dict({}, MAX)).is_null()
	var bad: Dictionary = _data(2)
	bad["panels"][1] = {"text_key": "P1"}
	assert_object(StorySequence.from_dict(bad, MAX)).is_null()


func test_size_counts_panels() -> void:
	assert_int(StorySequence.from_dict(_data(MAX), MAX).size()).is_equal(MAX)


func test_panel_returns_each_panel() -> void:
	var sequence: StorySequence = StorySequence.from_dict(_data(2), MAX)
	assert_str(sequence.panel(1).text_key).is_equal("P1")


func test_next_index_advances_until_done() -> void:
	var sequence: StorySequence = StorySequence.from_dict(_data(2), MAX)
	assert_int(sequence.next_index(0)).is_equal(1)
	assert_int(sequence.next_index(1)).is_equal(StorySequence.DONE)


func test_is_last() -> void:
	var sequence: StorySequence = StorySequence.from_dict(_data(2), MAX)
	assert_bool(sequence.is_last(0)).is_false()
	assert_bool(sequence.is_last(1)).is_true()
