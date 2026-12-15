extends GdUnitTestSuite
## Pruebas de TenderDuel (HU-44).

const WEIGHTS: Dictionary = {"trip": 1.0, "district": 5.0, "reputation": 0.2}


func test_score_adds_trips_districts_and_reputation() -> void:
	assert_float(TenderDuel.score(10, 2, 50, WEIGHTS)).is_equal(30.0)
	assert_float(TenderDuel.score(-3, -1, -5, WEIGHTS)).is_equal(0.0)


func test_counts_only_while_running() -> void:
	var tender: TenderDuel = TenderDuel.new(60.0)
	tender.add_player(3)
	tender.add_rival(2)
	assert_bool(tender.advance(30.0)).is_false()
	assert_float(tender.remaining()).is_equal(30.0)
	assert_bool(tender.advance(30.0)).is_true()
	tender.add_player(5)
	tender.add_rival(5)
	assert_int(tender.player_trips).is_equal(3)
	assert_int(tender.rival_trips).is_equal(2)


func test_result_after_closing() -> void:
	var tender: TenderDuel = TenderDuel.new(60.0)
	assert_int(tender.result(10.0, 5.0)).is_equal(TenderDuel.Result.RUNNING)
	tender.advance(60.0)
	assert_int(tender.result(10.0, 5.0)).is_equal(TenderDuel.Result.WON)
	assert_int(tender.result(5.0, 5.0)).is_equal(TenderDuel.Result.LOST)
