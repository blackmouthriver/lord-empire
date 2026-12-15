extends GdUnitTestSuite
## Pruebas de ChapterBook: capítulos en orden y cómo se avanza entre ellos.


func _chapter(id: String, beats: int) -> Dictionary:
	var list: Array = []
	for i: int in beats:
		list.append({"panels": [{"text_key": "A", "color": "#000000"}]})
	return {"id": id, "title_key": "T", "unlock_level": 1, "beats": list}


func _book() -> ChapterBook:
	return ChapterBook.from_list([_chapter("c1", 2), _chapter("c2", 1)], 4)


func test_reads_chapters_in_order() -> void:
	var book: ChapterBook = _book()
	assert_int(book.size()).is_equal(2)
	assert_str(book.chapter(1).id).is_equal("c2")
	assert_object(book.chapter(2)).is_null()
	assert_object(ChapterBook.from_list([{"id": "x"}], 4)).is_null()


func test_advance_goes_to_next_beat_then_next_chapter() -> void:
	var book: ChapterBook = _book()
	assert_array(book.advance(0, 0)).is_equal([0, 1])
	assert_array(book.advance(0, 1)).is_equal([1, 0])
	assert_array(book.advance(1, 0)).is_equal([2, 0])
	assert_array(book.advance(2, 0)).is_equal([2, 0])


func test_valid_progress() -> void:
	var book: ChapterBook = _book()
	assert_bool(book.is_valid_progress(0, 1, 3)).is_true()
	assert_bool(book.is_valid_progress(2, 0, 0)).is_true()
	assert_bool(book.is_valid_progress(0, 2, 0)).is_false()
	assert_bool(book.is_valid_progress(3, 0, 0)).is_false()
	assert_bool(book.is_valid_progress(0, 0, -1)).is_false()


func test_duel_waits_after_the_last_beat() -> void:
	var data: Dictionary = _chapter("c1", 1)
	data["duel"] = {
		"after_trips": 3,
		"pay_factor": 3.0,
		"money": 100,
		"panels": [{"text_key": "W", "color": "#000000"}],
	}
	var book: ChapterBook = ChapterBook.from_list([data], 4)
	assert_array(book.advance(0, 0)).is_equal([0, 1])
	assert_bool(book.is_valid_progress(0, 1, 0)).is_true()
	assert_array(book.after_duel(0)).is_equal([1, 0])
	assert_array(book.after_duel(5)).is_equal([5, 0])
