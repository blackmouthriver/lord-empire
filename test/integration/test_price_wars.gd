extends GdUnitTestSuite
## Integración: la guerra de precios del capítulo 2 (HU-33) con PriceWars, Chapters, el clima
## del tablero y los premios.

var _results: Array[bool] = []


func before_test() -> void:
	Orders.set_process(false)
	Economy.start()
	Rewards.start()
	Business.start()
	Progress.restore(5, 0.0)
	Chapters.restore(1, Chapters.book().chapter(1).size(), 0)
	PriceWars.start()
	Duels.start()
	_results.clear()
	EventBus.duel_finished.connect(_on_finished)


func after_test() -> void:
	EventBus.duel_finished.disconnect(_on_finished)
	PriceWars.start()
	Chapters.start()
	Progress.start()
	Rewards.start()
	Economy.start()
	Orders.set_process(true)


func _on_finished(won: bool, _chapter_index: int) -> void:
	_results.append(won)


func _trips(count: int) -> void:
	for i: int in count:
		EventBus.trip_completed.emit(Trip.new(Order.new(800 + i, 0, 1, 1), 0.0), true)


func _start_war() -> PriceWar:
	for i: int in Chapters.current().duel.after_trips + 1:
		_trips(1)
	return PriceWars.war()


func test_chapter_two_ends_with_a_price_war() -> void:
	var duel: DuelSpec = Chapters.book().chapter(1).duel
	assert_int(duel.kind).is_equal(DuelSpec.Kind.PRICE_WAR)
	for i: int in duel.win_sequence.size():
		var key: String = duel.win_sequence.panel(i).text_key
		assert_str(tr(key)).is_not_equal(key)


func test_war_starts_after_its_trips_and_the_vip_race_does_not() -> void:
	assert_object(PriceWars.war()).is_null()
	var war: PriceWar = _start_war()
	assert_object(war).is_not_null()
	assert_bool(Duels.is_running()).is_false()
	assert_float(PriceWars.pay_factor()).is_equal(Config.get_float("price_war", "pay_factor"))


func test_winning_pays_and_moves_the_story_on() -> void:
	var war: PriceWar = _start_war()
	var gold: int = Rewards.gold()
	_trips(4)
	EventBus.driver_delivered.emit(BigNumber.from_float(10.0), Vector2.ZERO)
	EventBus.rival_score_changed.emit(0, Rivals.rival_trips_today() + 2)
	assert_int(war.player_trips).is_equal(5)
	assert_int(war.rival_trips).is_equal(2)
	PriceWars.advance(war.duration_s)
	assert_array(_results).is_equal([true])
	assert_int(Rewards.gold()).is_greater(gold)
	assert_int(GameState.chapter_index).is_equal(2)
	assert_float(PriceWars.pay_factor()).is_equal(1.0)


func test_losing_allows_a_rematch() -> void:
	var war: PriceWar = _start_war()
	EventBus.rival_score_changed.emit(0, Rivals.rival_trips_today() + 3)
	PriceWars.advance(war.duration_s)
	assert_array(_results).is_equal([false])
	assert_int(GameState.chapter_index).is_equal(1)
	assert_object(_start_war()).is_not_null()
