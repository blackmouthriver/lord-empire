extends GdUnitTestSuite
## Integración: el capítulo 2 (HU-32) con la panadería: se abre, paga, se quema y se reconstruye
## con seguro o préstamo.


func before_test() -> void:
	Economy.start()
	Rewards.start()
	Progress.restore(5, 0.0)
	Chapters.restore(1, 0, 0)
	Business.start()


func after_test() -> void:
	Business.start()
	Chapters.start()
	Progress.start()
	Rewards.start()
	Economy.start()


func _trips(count: int) -> void:
	for i: int in count:
		EventBus.trip_completed.emit(Trip.new(Order.new(700 + i, 0, 1, 1), 0.0), true)


func _burn() -> void:
	Chapters.check()
	_trips(Chapters.current().beats[1].after_trips)


func test_chapter_two_data_is_valid_and_translated() -> void:
	var chapter: Chapter = Chapters.book().chapter(1)
	assert_str(chapter.id).is_equal("chapter_2")
	assert_str(tr(chapter.title_key)).is_not_equal(chapter.title_key)
	for beat: ChapterBeat in chapter.beats:
		for i: int in beat.sequence.size():
			var key: String = beat.sequence.panel(i).text_key
			assert_str(tr(key)).is_not_equal(key)


func test_intro_opens_the_bakery_and_it_pays() -> void:
	assert_bool(Chapters.check()).is_true()
	assert_int(GameState.bakery_state).is_equal(BakeryRules.State.OPEN)
	var before: float = GameState.money.to_float()
	Business.advance(Business.rules().pay_every_s)
	assert_float(GameState.money.to_float()).is_equal_approx(
		before + Business.rules().income(Business.rules().pay_every_s), 0.01
	)


func test_fire_closes_it_and_the_story_waits_for_a_choice() -> void:
	_burn()
	assert_bool(Business.is_waiting_choice()).is_true()
	var before: float = GameState.money.to_float()
	Business.advance(600.0)
	assert_float(GameState.money.to_float()).is_equal(before)
	_trips(20)
	assert_int(GameState.chapter_beat).is_equal(2)


func test_insurance_costs_now_and_reopens() -> void:
	_burn()
	GameState.add_money(BigNumber.from_float(5000.0))
	var before: float = GameState.money.to_float()
	assert_bool(Business.choose(BakeryRules.Choice.INSURANCE)).is_true()
	assert_float(GameState.money.to_float()).is_equal(before - Business.rules().insurance_cost)
	assert_int(GameState.bakery_state).is_equal(BakeryRules.State.OPEN)
	assert_float(GameState.bakery_loan_left).is_equal(0.0)


func test_loan_reopens_and_the_bank_takes_half() -> void:
	_burn()
	assert_bool(Business.choose(BakeryRules.Choice.LOAN)).is_true()
	assert_float(GameState.bakery_loan_left).is_equal(Business.rules().loan_repay)
	var before: float = GameState.money.to_float()
	var seconds: float = Business.rules().pay_every_s
	Business.advance(seconds)
	var half: float = Business.rules().income(seconds) * Business.rules().loan_share
	assert_float(GameState.money.to_float()).is_equal_approx(before + half, 0.01)
	assert_float(GameState.bakery_loan_left).is_equal_approx(
		Business.rules().loan_repay - half, 0.01
	)


func test_recovery_comes_after_the_choice() -> void:
	_burn()
	Business.choose(BakeryRules.Choice.LOAN)
	var gold: int = Rewards.gold()
	_trips(Chapters.current().beats[2].after_trips)
	assert_int(Rewards.gold()).is_greater(gold)


func test_bad_saved_bakery_is_ignored() -> void:
	Business.restore(9, 0.0, 0.0)
	assert_int(GameState.bakery_state).is_equal(BakeryRules.State.NONE)
	Business.restore(BakeryRules.State.OPEN, 100.0, 5.0)
	assert_float(GameState.bakery_loan_left).is_equal(100.0)
