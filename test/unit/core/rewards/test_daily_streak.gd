extends GdUnitTestSuite
## Pruebas de DailyStreak: un premio por día, racha de 7, reinicio y reloj atrasado.


func test_first_claim_is_day_one() -> void:
	var streak: DailyStreak = DailyStreak.new()
	assert_int(streak.check(100)).is_equal(DailyStreak.Check.OK)
	assert_int(streak.next_day(100, 7)).is_equal(1)
	assert_int(streak.claim(100, 7)).is_equal(1)
	assert_int(streak.check(100)).is_equal(DailyStreak.Check.ALREADY_CLAIMED)
	assert_int(streak.claim(100, 7)).is_equal(0)
	assert_int(streak.next_day(100, 7)).is_equal(1)


func test_consecutive_days_build_the_streak_and_cycle() -> void:
	var streak: DailyStreak = DailyStreak.new()
	for i: int in 7:
		assert_int(streak.claim(100 + i, 7)).is_equal(i + 1)
	assert_int(streak.claim(107, 7)).is_equal(1)


func test_missing_a_day_restarts() -> void:
	var streak: DailyStreak = DailyStreak.new(100, 4)
	assert_int(streak.next_day(101, 7)).is_equal(5)
	assert_int(streak.claim(103, 7)).is_equal(1)


func test_clock_back_gives_nothing() -> void:
	var streak: DailyStreak = DailyStreak.new(100, 3)
	assert_int(streak.check(99)).is_equal(DailyStreak.Check.CLOCK_BACK)
	assert_int(streak.claim(99, 7)).is_equal(0)
	assert_int(streak.last_day).is_equal(100)
