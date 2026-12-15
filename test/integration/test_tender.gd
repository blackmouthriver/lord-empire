extends GdUnitTestSuite
## Integración (HU-44): capítulo 4. La alcaldía congela la sede hasta que el abogado la libera,
## y la licitación del aeropuerto se gana con viajes, barrios y reputación.

const CHAPTER: int = 3


func before_test() -> void:
	Economy.start()
	Zones.start()
	Headquarters.start()
	Tender.start()
	GameState.reputation = 50
	GameState.add_money(BigNumber.from_float(1e6))
	Progress.restore(Chapters.book().chapter(CHAPTER).unlock_level, 0.0)


func after_test() -> void:
	Tender.start()
	Chapters.start()
	Headquarters.start()
	Zones.start()
	Economy.start()
	Progress.start()


func _run_beat(beat: int) -> void:
	Chapters.restore(CHAPTER, beat, 0)
	GameState.chapter_trips = Chapters.current().beats[beat].after_trips
	assert_bool(Chapters.check()).is_true()


func _start_tender() -> void:
	var duel_beat: int = Chapters.book().chapter(CHAPTER).size()
	Chapters.restore(CHAPTER, duel_beat, Chapters.book().chapter(CHAPTER).duel.after_trips)
	assert_bool(Tender.try_start()).is_true()


func test_city_hall_freezes_and_frees_the_headquarters() -> void:
	_run_beat(1)
	assert_bool(Headquarters.is_frozen()).is_true()
	GameState.has_hired_before = true
	assert_bool(Headquarters.upgrade()).is_false()
	_run_beat(2)
	assert_bool(Headquarters.is_frozen()).is_false()
	GameState.has_hired_before = false


func test_frozen_headquarters_is_saved() -> void:
	SaveGame.set_storage(MemorySaveStorage.new())
	_run_beat(1)
	assert_bool(SaveGame.save_game()).is_true()
	Headquarters.start()
	SaveGame.load_game()
	assert_bool(Headquarters.is_frozen()).is_true()


func test_tender_won_with_more_points() -> void:
	_start_tender()
	var gold: int = GameState.gold_bars
	for i: int in 20:
		Tender.tender().add_player(1)
	Tender.advance(Tender.tender().duration_s)
	assert_object(Tender.tender()).is_null()
	assert_int(GameState.chapter_index).is_equal(CHAPTER + 1)
	assert_int(GameState.gold_bars).is_greater(gold)


func test_tender_lost_gives_a_rematch() -> void:
	GameState.reputation = 0
	_start_tender()
	Tender.tender().add_rival(50)
	Tender.advance(Tender.tender().duration_s)
	assert_int(GameState.chapter_index).is_equal(CHAPTER)
	assert_int(GameState.chapter_trips).is_equal(0)
