extends GdUnitTestSuite
## Pruebas de PassengerStory y PassengerBook: lectura, a quién le toca y avance válido.


func _list() -> Array:
	return [
		{
			"id": "aurelio",
			"name_key": "A",
			"unlock_level": 2,
			"steps": [{"line": "A1", "money": 100}, {"line": "A2", "money": 200, "gold": 1}],
		},
		{
			"id": "camila",
			"name_key": "C",
			"unlock_level": 4,
			"steps": [{"line": "C1", "money": 50}]
		},
	]


func test_story_reads_steps() -> void:
	var story: PassengerStory = PassengerStory.from_dict(_list()[0])
	assert_int(story.step_count()).is_equal(2)
	assert_str(story.step_texts[1]).is_equal("A2")
	assert_int(story.step_rewards[1].gold).is_equal(1)
	assert_bool(story.is_valid()).is_true()
	(
		assert_object(
			PassengerStory.from_dict({"id": "x", "name_key": "X", "unlock_level": 1, "steps": []})
		)
		. is_null()
	)
	assert_object(PassengerStory.from_dict({"id": "x"})).is_null()
	var bad: Dictionary = _list()[0].duplicate(true)
	bad["steps"] = [{"money": 1}]
	assert_object(PassengerStory.from_dict(bad)).is_null()


func test_next_due_follows_level_and_progress() -> void:
	var book: PassengerBook = PassengerBook.from_list(_list())
	assert_object(book.next_due({}, 1)).is_null()
	assert_str(book.next_due({}, 2).id).is_equal("aurelio")
	assert_object(book.next_due({"aurelio": 2}, 3)).is_null()
	assert_str(book.next_due({"aurelio": 2}, 4).id).is_equal("camila")
	assert_str(book.find("camila").id).is_equal("camila")
	assert_object(book.find("nadie")).is_null()
	assert_object(PassengerBook.from_list([3])).is_null()


func test_done_and_valid_progress() -> void:
	var book: PassengerBook = PassengerBook.from_list(_list())
	var aurelio: PassengerStory = book.find("aurelio")
	assert_int(PassengerBook.done({"aurelio": 9}, aurelio)).is_equal(2)
	assert_int(PassengerBook.done({"aurelio": "x"}, aurelio)).is_equal(0)
	assert_bool(book.is_valid_progress({"aurelio": 1})).is_true()
	assert_bool(book.is_valid_progress({"aurelio": 3})).is_false()
	assert_bool(book.is_valid_progress({"nadie": 0})).is_false()
