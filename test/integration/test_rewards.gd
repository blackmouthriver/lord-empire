extends GdUnitTestSuite
## Integración: recompensa diaria (HU-25) con el gestor Rewards, el reloj y el guardado.

const DAY_S: float = 86400.0
## Mediodía de un día cualquiera en UTC.
const START: float = 20437.0 * DAY_S + 12.0 * 3600.0

var _clock: FakeClock


func before_test() -> void:
	_clock = FakeClock.new(START)
	Services.set_clock(_clock)
	Economy.start()
	Progress.start()
	Rewards.start()


func after_test() -> void:
	Services.set_clock(SystemClock.new())
	Economy.start()
	Rewards.start()


func test_claim_once_per_day() -> void:
	assert_bool(Rewards.can_claim_daily()).is_true()
	var before: float = GameState.money.to_float()
	var reward: Reward = Rewards.claim_daily()
	assert_object(reward).is_not_null()
	assert_float(GameState.money.to_float()).is_equal_approx(before + reward.money, 0.001)
	assert_bool(Rewards.can_claim_daily()).is_false()
	assert_object(Rewards.claim_daily()).is_null()
	_clock.advance(DAY_S)
	assert_bool(Rewards.can_claim_daily()).is_true()
	assert_int(Rewards.current_day()).is_equal(2)


func test_last_day_of_the_streak_gives_gold() -> void:
	for i: int in Rewards.cycle_days():
		Rewards.claim_daily()
		_clock.advance(DAY_S)
	var last: Reward = Rewards.daily_reward_for(Rewards.cycle_days())
	assert_int(last.gold).is_greater(0)
	assert_int(Rewards.gold()).is_equal(last.gold)


func test_clock_back_gives_nothing() -> void:
	Rewards.claim_daily()
	_clock.advance(-3.0 * DAY_S)
	assert_bool(Rewards.is_clock_back()).is_true()
	assert_bool(Rewards.can_claim_daily()).is_false()


func test_day_changes_at_local_midnight() -> void:
	_clock.offset_s = -5.0 * 3600.0
	_clock.current_unix = 20437.0 * DAY_S + 4.0 * 3600.0
	Rewards.claim_daily()
	# 4:00 UTC son las 23:00 en UTC-5: a las 23:30 sigue siendo el mismo día local.
	_clock.current_unix += 0.5 * 3600.0
	assert_bool(Rewards.can_claim_daily()).is_false()
	# A las 00:30 locales ya es otro día.
	_clock.current_unix += 1.0 * 3600.0
	assert_bool(Rewards.can_claim_daily()).is_true()


func test_money_grows_with_the_stage() -> void:
	var base: float = Rewards.daily_reward_for(1).money
	var levels: Array[int] = Config.get_int_array("career", "stage_levels")
	Progress.restore(levels[1], 0.0)
	assert_float(Rewards.daily_reward_for(1).money).is_greater(base)
	Progress.start()


func test_streak_and_gold_are_saved() -> void:
	SaveGame.set_storage(MemorySaveStorage.new())
	Rewards.restore(Rewards.today() - 1, 4, 9)
	assert_bool(SaveGame.save_game()).is_true()
	Rewards.start()
	SaveGame.load_game()
	SaveGame.set_storage(FileSaveStorage.new())
	assert_int(Rewards.gold()).is_equal(9)
	assert_int(Rewards.current_day()).is_equal(5)
