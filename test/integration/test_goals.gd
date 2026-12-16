extends GdUnitTestSuite
## Integración (HU-66, HU-67): pase de temporada y logros con los gestores SeasonPass,
## Achievements, Rewards, el reloj y el guardado.

const DAY_S: float = 86400.0
## 2026-12-16 a mediodía en UTC (día 20803).
const START: float = 20803.0 * DAY_S + 12.0 * 3600.0

var _clock: FakeClock


func before_test() -> void:
	_clock = FakeClock.new(START)
	Services.set_clock(_clock)
	Economy.start()
	Progress.start()
	Rewards.start()
	GoldShop.start()
	SeasonPass.start()
	Achievements.start()


func after_test() -> void:
	Services.set_clock(SystemClock.new())
	Economy.start()
	Progress.start()
	Rewards.start()
	GoldShop.start()
	SeasonPass.start()
	Achievements.start()


func _points_per_level() -> int:
	return SeasonPass.rules().points_per_level


func test_challenges_give_pass_points_and_levels_pay_once() -> void:
	var per_challenge: int = SeasonPass.rules().points_per_challenge
	var challenge: Challenge = Challenge.new(ChallengeSpec.new(), 1)
	EventBus.challenge_completed.emit(challenge)
	assert_int(GameState.pass_points).is_equal(per_challenge)
	SeasonPass.add_points(_points_per_level())
	assert_int(SeasonPass.level()).is_greater_equal(1)
	assert_bool(SeasonPass.has_unclaimed()).is_true()
	var before: float = GameState.money.to_float()
	var reward: Reward = SeasonPass.claim(1)
	assert_object(reward).is_not_null()
	assert_float(GameState.money.to_float()).is_equal_approx(before + reward.money, 0.01)
	assert_object(SeasonPass.claim(1)).is_null()
	assert_object(SeasonPass.claim(SeasonPass.rules().level_count())).is_null()


func test_new_month_starts_a_new_season() -> void:
	SeasonPass.add_points(_points_per_level() * 2)
	SeasonPass.claim(1)
	assert_int(SeasonPass.month()).is_equal(12)
	_clock.advance(16.0 * DAY_S)
	assert_int(SeasonPass.month()).is_equal(1)
	assert_int(SeasonPass.level()).is_equal(0)
	assert_bool(SeasonPass.is_claimed(1)).is_false()


func test_pass_paint_reward_is_owned_but_not_worn() -> void:
	var rules: SeasonPassRules = SeasonPass.rules()
	var level: int = -1
	for number: int in range(1, rules.level_count() + 1):
		if not rules.free_reward(number).paint.is_empty():
			level = number
			break
	assert_int(level).is_greater(0)
	SeasonPass.add_points(level * _points_per_level())
	var paint: String = SeasonPass.claim(level).paint
	assert_bool(GameState.owned_paints.has(paint)).is_true()
	assert_str(GameState.taxi_paint).is_not_equal(paint)


func test_premium_rewards_exist_but_are_never_claimed_here() -> void:
	assert_object(SeasonPass.reward_for(1, true)).is_not_null()
	assert_bool(SeasonPass.reward_for(1, true).is_empty()).is_false()


func test_first_trip_unlocks_an_achievement_with_points() -> void:
	var spec: AchievementRules.Spec = Achievements.rules().find("first_trip")
	var money: float = GameState.money.to_float()
	EventBus.trip_completed.emit(Trip.new(Order.new(1, 0, 1, 1), 0.0), true)
	assert_bool(Achievements.is_done("first_trip")).is_true()
	assert_float(GameState.money.to_float()).is_greater_equal(money + spec.reward.money)
	assert_int(GameState.pass_points).is_greater_equal(spec.pass_points)
	EventBus.trip_completed.emit(Trip.new(Order.new(2, 0, 1, 1), 0.0), true)
	assert_int(GameState.achievements_done.count("first_trip")).is_equal(1)
	assert_float(GameState.achievement_stats["trips"]).is_equal(2.0)


func test_money_record_never_goes_down() -> void:
	GameState.add_money(BigNumber.from_float(5000.0))
	var record: float = GameState.achievement_stats["max_money"]
	GameState.try_spend(BigNumber.from_float(4000.0))
	assert_float(GameState.achievement_stats["max_money"]).is_equal(record)


func test_new_stage_opens_its_fixed_chest() -> void:
	var chest: Reward = Achievements.chest_for(1)
	var gold: int = GameState.gold_bars
	var opened: Array[int] = []
	var listen: Callable = func(stage: int, _reward: Reward) -> void: opened.append(stage)
	EventBus.stage_chest_opened.connect(listen)
	var level: int = Config.get_int_array("career", "stage_levels")[1]
	Progress.restore(level, 0.0)
	EventBus.leveled_up.emit(level, true)
	EventBus.stage_chest_opened.disconnect(listen)
	assert_array(opened).contains_exactly([1])
	assert_int(GameState.gold_bars).is_equal(gold + chest.gold)


func test_pass_and_achievements_are_saved() -> void:
	SaveGame.set_storage(MemorySaveStorage.new())
	EventBus.trip_completed.emit(Trip.new(Order.new(1, 0, 1, 1), 0.0), true)
	SeasonPass.add_points(_points_per_level())
	SeasonPass.claim(1)
	var points: int = GameState.pass_points
	assert_bool(SaveGame.save_game()).is_true()
	SeasonPass.start()
	Achievements.start()
	SaveGame.load_game()
	SaveGame.set_storage(FileSaveStorage.new())
	assert_int(GameState.pass_points).is_equal(points)
	assert_bool(SeasonPass.is_claimed(1)).is_true()
	assert_bool(Achievements.is_done("first_trip")).is_true()
