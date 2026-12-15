extends GdUnitTestSuite
## Pruebas de DuelRace: la carrera contra el taxi de Salgado por el pasajero VIP.


func test_rival_seconds_give_the_player_an_edge() -> void:
	assert_float(DuelRace.rival_seconds(10, 1.5, 1.4, 10.0, 20.0)).is_equal_approx(31.0, 0.001)
	assert_float(DuelRace.rival_seconds(0, 1.5, 1.4, 10.0, 20.0)).is_equal(20.0)
	assert_float(DuelRace.rival_seconds(10, 1.5, 0.5, 0.0, 0.0)).is_equal(15.0)


func test_picking_up_first_and_arriving_on_time_wins() -> void:
	var race: DuelRace = DuelRace.new(30.0)
	assert_float(race.remaining(10.0)).is_equal(20.0)
	assert_int(race.pick_up(25.0)).is_equal(DuelRace.Result.RUNNING)
	assert_float(race.remaining(26.0)).is_equal(0.0)
	assert_int(race.tick(100.0)).is_equal(DuelRace.Result.RUNNING)
	assert_int(race.deliver(true)).is_equal(DuelRace.Result.WON)


func test_rival_arriving_first_loses() -> void:
	var race: DuelRace = DuelRace.new(30.0)
	assert_int(race.tick(31.0)).is_equal(DuelRace.Result.LOST)
	var late_pickup: DuelRace = DuelRace.new(30.0)
	assert_int(late_pickup.pick_up(31.0)).is_equal(DuelRace.Result.LOST)


func test_late_delivery_or_failure_loses() -> void:
	var race: DuelRace = DuelRace.new(30.0)
	race.pick_up(5.0)
	assert_int(race.deliver(false)).is_equal(DuelRace.Result.LOST)
	var failed: DuelRace = DuelRace.new(30.0)
	assert_int(failed.fail()).is_equal(DuelRace.Result.LOST)
	assert_int(failed.deliver(true)).is_equal(DuelRace.Result.LOST)
