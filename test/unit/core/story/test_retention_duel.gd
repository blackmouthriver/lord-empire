extends GdUnitTestSuite
## Pruebas de RetentionDuel (HU-43).


func _duel() -> RetentionDuel:
	return RetentionDuel.new(100.0, 30.0, 10.0, 1)


func test_offer_arrives_after_the_wait() -> void:
	var duel: RetentionDuel = _duel()
	assert_int(duel.advance(20.0)).is_equal(RetentionDuel.Step.NONE)
	assert_int(duel.advance(10.0)).is_equal(RetentionDuel.Step.NEW_OFFER)
	assert_bool(duel.offer_active).is_true()


func test_keeping_closes_the_offer() -> void:
	var duel: RetentionDuel = _duel()
	duel.advance(30.0)
	assert_bool(duel.keep()).is_true()
	assert_bool(duel.keep()).is_false()
	assert_int(duel.kept).is_equal(1)


func test_unanswered_offer_loses_a_driver() -> void:
	var duel: RetentionDuel = _duel()
	duel.advance(30.0)
	assert_int(duel.advance(10.0)).is_equal(RetentionDuel.Step.OFFER_EXPIRED)
	assert_int(duel.lost).is_equal(1)
	assert_int(duel.result()).is_equal(RetentionDuel.Result.RUNNING)


func test_losing_too_many_drivers_loses_the_duel() -> void:
	var duel: RetentionDuel = _duel()
	for i: int in 2:
		duel.advance(30.0)
		duel.advance(10.0)
	assert_int(duel.result()).is_equal(RetentionDuel.Result.LOST)
	assert_int(duel.advance(30.0)).is_equal(RetentionDuel.Step.NONE)


func test_holding_until_the_end_wins() -> void:
	var duel: RetentionDuel = _duel()
	for i: int in 10:
		if duel.advance(10.0) == RetentionDuel.Step.NEW_OFFER:
			duel.keep()
	assert_float(duel.remaining()).is_equal(0.0)
	assert_int(duel.result()).is_equal(RetentionDuel.Result.WON)


func test_cancelled_offer_costs_nothing() -> void:
	var duel: RetentionDuel = _duel()
	duel.advance(30.0)
	duel.cancel_offer()
	assert_bool(duel.offer_active).is_false()
	assert_int(duel.lost).is_equal(0)


func test_counter_cost() -> void:
	assert_float(RetentionDuel.counter_cost(20.0, 3.0)).is_equal(60.0)
	assert_float(RetentionDuel.counter_cost(-5.0, 3.0)).is_equal(0.0)
