extends GdUnitTestSuite
## Pruebas de RivalScore: marcador del día, quién gana y cambio de día.


func test_counts_and_leader() -> void:
	var score: RivalScore = RivalScore.new(600.0)
	assert_int(score.leader()).is_equal(RivalScore.Leader.TIED)
	score.add_player_trip()
	assert_int(score.leader()).is_equal(RivalScore.Leader.PLAYER)
	score.add_rival_trip()
	score.add_rival_trip()
	assert_int(score.player_trips).is_equal(1)
	assert_int(score.rival_trips).is_equal(2)
	assert_int(score.leader()).is_equal(RivalScore.Leader.RIVAL)


func test_new_day_resets() -> void:
	var score: RivalScore = RivalScore.new(600.0)
	score.add_player_trip()
	assert_bool(score.advance(599.0)).is_false()
	assert_int(score.player_trips).is_equal(1)
	assert_bool(score.advance(2.0)).is_true()
	assert_int(score.player_trips).is_equal(0)
	assert_float(score.elapsed_s).is_equal_approx(1.0, 0.001)


func test_negative_time_does_nothing() -> void:
	var score: RivalScore = RivalScore.new(600.0)
	assert_bool(score.advance(-50.0)).is_false()
	assert_float(score.elapsed_s).is_equal(0.0)


func test_restore_fixes_bad_values() -> void:
	var score: RivalScore = RivalScore.new(600.0)
	score.restore(120.0, 4, 6)
	assert_float(score.elapsed_s).is_equal(120.0)
	assert_int(score.player_trips).is_equal(4)
	assert_int(score.rival_trips).is_equal(6)
	score.restore(-5.0, -1, -2)
	assert_float(score.elapsed_s).is_equal(0.0)
	assert_int(score.player_trips).is_equal(0)
	score.restore(900.0, 3, 3)
	assert_int(score.player_trips).is_equal(0)
	assert_float(score.elapsed_s).is_equal(0.0)
