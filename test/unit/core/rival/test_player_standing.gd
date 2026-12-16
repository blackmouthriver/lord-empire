extends GdUnitTestSuite
## Pruebas de PlayerStanding (HU-78): cuándo pierde el jugador la ciudad.


func test_loses_after_days_with_a_dominant_rival() -> void:
	var standing: PlayerStanding = PlayerStanding.new()
	assert_bool(standing.end_day(true, 0.7, 0.6, 3)).is_false()
	assert_bool(standing.in_danger()).is_true()
	assert_int(standing.days_left(3)).is_equal(2)
	assert_bool(standing.end_day(true, 0.6, 0.6, 3)).is_false()
	assert_bool(standing.end_day(true, 0.8, 0.6, 3)).is_true()
	assert_int(standing.losses).is_equal(1)
	assert_int(standing.danger_days).is_equal(0)


func test_a_good_day_resets_the_danger() -> void:
	var standing: PlayerStanding = PlayerStanding.new()
	standing.end_day(true, 0.7, 0.6, 3)
	standing.end_day(true, 0.5, 0.6, 3)
	assert_bool(standing.in_danger()).is_false()
	assert_int(standing.days_left(3)).is_equal(3)


func test_not_counted_before_the_race() -> void:
	var standing: PlayerStanding = PlayerStanding.new()
	for i: int in 5:
		assert_bool(standing.end_day(false, 1.0, 0.6, 1)).is_false()
	assert_int(standing.losses).is_equal(0)


func test_save_round_trip() -> void:
	var standing: PlayerStanding = PlayerStanding.new()
	standing.danger_days = 2
	standing.losses = 1
	var back: PlayerStanding = PlayerStanding.from_dict(standing.to_dict())
	assert_int(back.danger_days).is_equal(2)
	assert_int(back.losses).is_equal(1)
	assert_object(PlayerStanding.from_dict({"danger_days": -1, "losses": 0})).is_null()
	assert_object(PlayerStanding.from_dict({"danger_days": "x", "losses": 0})).is_null()
