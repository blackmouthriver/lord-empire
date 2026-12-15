extends GdUnitTestSuite
## Integración (HU-43): capítulo 3. Salgado se lleva a los mejores conductores y en el duelo
## el jugador debe retener a su equipo igualando sus ofertas.

const CHAPTER: int = 2


func before_test() -> void:
	Economy.start()
	Fleet.start()
	Company.start()
	Shops.start()
	Retention.start()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 43
	Retention.set_rng(rng)
	Garage.restore("own", true, 0.0, 0.0, false)
	GameState.add_money(BigNumber.from_float(1e6))
	Progress.restore(Chapters.book().chapter(CHAPTER).unlock_level, 0.0)
	for i: int in 3:
		assert_bool(Fleet.buy_car()).is_true()
		assert_bool(Fleet.hire_driver()).is_true()


func after_test() -> void:
	Retention.start()
	Chapters.start()
	Garage.start()
	Fleet.start()
	Economy.start()
	Progress.start()
	GameState.has_hired_before = false


func _start_duel() -> void:
	var duel_beat: int = Chapters.book().chapter(CHAPTER).size()
	Chapters.restore(CHAPTER, duel_beat, Chapters.book().chapter(CHAPTER).duel.after_trips)
	assert_bool(Retention.try_start()).is_true()


func _wait_offer() -> void:
	Retention.advance(Config.get_float("retention", "offer_every_s"))


func test_chapter_three_takes_the_best_drivers_but_leaves_one() -> void:
	Chapters.restore(CHAPTER, 1, 0)
	GameState.chapter_trips = Chapters.current().beats[1].after_trips
	assert_bool(Chapters.check()).is_true()
	var taken: int = int(Config.get_float("retention", "poach_count"))
	assert_int(Fleet.driver_count()).is_equal(3 - taken)


func test_matching_the_offer_keeps_the_driver() -> void:
	_start_duel()
	_wait_offer()
	assert_bool(Retention.has_offer()).is_true()
	var money: float = GameState.money.to_float()
	assert_bool(Retention.keep()).is_true()
	assert_float(money - GameState.money.to_float()).is_equal_approx(Retention.counter_cost(), 0.01)
	Retention.advance(Config.get_float("retention", "offer_window_s"))
	assert_int(Fleet.driver_count()).is_equal(3)


func test_ignored_offers_lose_drivers_and_the_duel() -> void:
	_start_duel()
	for i: int in int(Config.get_float("retention", "max_lost")) + 1:
		_wait_offer()
		Retention.advance(Config.get_float("retention", "offer_window_s"))
	assert_object(Retention.duel()).is_null()
	assert_int(Fleet.driver_count()).is_less(3)
	assert_int(GameState.chapter_index).is_equal(CHAPTER)
	assert_int(GameState.chapter_trips).is_equal(0)


func test_holding_the_team_wins_the_chapter() -> void:
	_start_duel()
	var gold: int = GameState.gold_bars
	var step: float = Config.get_float("retention", "offer_window_s") / 2.0
	for i: int in 2000:
		if Retention.duel() == null:
			break
		Retention.advance(step)
		if Retention.has_offer():
			Retention.keep()
	assert_object(Retention.duel()).is_null()
	assert_int(GameState.chapter_index).is_equal(CHAPTER + 1)
	assert_int(GameState.gold_bars).is_greater(gold)
