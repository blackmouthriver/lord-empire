extends GdUnitTestSuite
## Integración: el capítulo 1 (HU-29) con el gestor Chapters, el dinero y los premios.

const START: float = 70000.0

var _beats: Array[String] = []
var _lost: float = 0.0


func before_test() -> void:
	Economy.start()
	Rewards.start()
	Progress.restore(3, 0.0)
	Chapters.start()
	_beats.clear()
	_lost = 0.0
	EventBus.chapter_beat_reached.connect(_on_beat)


func after_test() -> void:
	EventBus.chapter_beat_reached.disconnect(_on_beat)
	Progress.start()
	Chapters.start()
	Rewards.start()
	Economy.start()


func _on_beat(chapter_index: int, beat_index: int, lost: float, _reward: Reward) -> void:
	_beats.append("%d:%d" % [chapter_index, beat_index])
	_lost += lost


func _trips(count: int) -> void:
	var order: Order = Order.new(1, 0, 1, 1)
	for i: int in count:
		EventBus.trip_completed.emit(Trip.new(order, START), true)


func test_chapter_one_data_is_valid_and_translated() -> void:
	var chapter: Chapter = Chapters.book().chapter(0)
	assert_object(chapter).is_not_null()
	assert_str(tr(chapter.title_key)).is_not_equal(chapter.title_key)
	for beat: ChapterBeat in chapter.beats:
		_assert_translated(beat.sequence)
	_assert_translated(chapter.duel.win_sequence)


func _assert_translated(sequence: StorySequence) -> void:
	for i: int in sequence.size():
		var key: String = sequence.panel(i).text_key
		assert_str(tr(key)).is_not_equal(key)


func test_intro_waits_for_the_unlock_level() -> void:
	Progress.restore(2, 0.0)
	assert_bool(Chapters.check()).is_false()
	Progress.restore(3, 0.0)
	assert_bool(Chapters.check()).is_true()
	assert_array(_beats).is_equal(["0:0"])


func test_fall_takes_only_a_part_of_the_money() -> void:
	Chapters.check()
	GameState.add_money(BigNumber.from_float(1000.0))
	var before: float = GameState.money.to_float()
	_trips(5)
	assert_array(_beats).is_equal(["0:0", "0:1"])
	assert_float(_lost).is_greater(0.0)
	var cap: float = before * Config.get_float("story", "max_loss_fraction")
	assert_float(_lost).is_less_equal(cap)


func test_recovery_pays_and_finishes_the_chapter() -> void:
	Chapters.check()
	_trips(5)
	var gold: int = Rewards.gold()
	_trips(4)
	assert_array(_beats).is_equal(["0:0", "0:1", "0:2"])
	assert_int(Rewards.gold()).is_greater(gold)
	assert_int(GameState.chapter_index).is_equal(0)
	assert_bool(Chapters.current().is_duel_pending(GameState.chapter_beat)).is_true()
	assert_bool(Chapters.check()).is_false()
	Chapters.finish_duel()
	assert_int(GameState.chapter_index).is_equal(1)
	assert_str(Chapters.current().id).is_equal("chapter_2")


func test_bad_progress_restarts_the_story() -> void:
	Chapters.restore(0, 9, 0)
	assert_int(GameState.chapter_beat).is_equal(0)
	Chapters.restore(0, 2, 3)
	assert_int(GameState.chapter_beat).is_equal(2)
	assert_int(GameState.chapter_trips).is_equal(3)
