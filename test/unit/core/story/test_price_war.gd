extends GdUnitTestSuite
## Pruebas de PriceWar: el marcador de la guerra de precios contra Salgado.


func test_more_trips_than_salgado_wins_at_the_end() -> void:
	var war: PriceWar = PriceWar.new(100.0)
	war.add_player(5)
	war.add_rival(3)
	assert_int(war.advance(60.0)).is_equal(PriceWar.Result.RUNNING)
	assert_float(war.remaining()).is_equal(40.0)
	assert_int(war.advance(60.0)).is_equal(PriceWar.Result.WON)
	assert_float(war.remaining()).is_equal(0.0)


func test_tie_or_fewer_trips_loses() -> void:
	var war: PriceWar = PriceWar.new(10.0)
	war.add_player(3)
	war.add_rival(3)
	assert_int(war.advance(10.0)).is_equal(PriceWar.Result.LOST)


func test_trips_after_the_end_do_not_count() -> void:
	var war: PriceWar = PriceWar.new(10.0)
	war.advance(10.0)
	war.add_player(4)
	war.add_rival(-2)
	assert_int(war.player_trips).is_equal(0)
	assert_int(war.rival_trips).is_equal(0)


func test_rival_delta_handles_a_new_day() -> void:
	assert_int(PriceWar.rival_delta(3, 5)).is_equal(2)
	assert_int(PriceWar.rival_delta(7, 2)).is_equal(2)
	assert_int(PriceWar.rival_delta(4, 4)).is_equal(0)
