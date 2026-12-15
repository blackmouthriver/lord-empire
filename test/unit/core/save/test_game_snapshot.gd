extends GdUnitTestSuite
## Pruebas de GameSnapshot: ida y vuelta del estado y datos mal formados.


func _snapshot() -> GameSnapshot:
	var order: Order = Order.new(7, 10, 20, 6)
	order.pay = BigNumber.from_float(68.0)
	order.time_limit_s = 25.0
	var trip: Trip = Trip.new(order, 900.0)
	trip.pick_up()
	var shot: GameSnapshot = GameSnapshot.new()
	shot.money = BigNumber.from_float(1234.5)
	shot.player_name = "José Ñúñez"
	shot.level = 4
	shot.xp = 12.5
	shot.taxi_node = 76
	shot.reputation = 55
	shot.fuel = 3.25
	shot.trip = trip
	return shot


## Simula escribir y leer el JSON (los enteros vuelven como float).
func _through_json(data: Dictionary) -> Dictionary:
	return JSON.parse_string(JSON.stringify(data))


func test_round_trip_keeps_state() -> void:
	var data: Dictionary = _through_json(_snapshot().to_dict(1000.0))
	var loaded: GameSnapshot = GameSnapshot.from_dict(data, 5000.0)
	assert_object(loaded).is_not_null()
	assert_float(loaded.saved_at).is_equal(1000.0)
	assert_float(loaded.money.to_float()).is_equal_approx(1234.5, 0.001)
	assert_str(loaded.player_name).is_equal("José Ñúñez")
	assert_int(loaded.level).is_equal(4)
	assert_float(loaded.xp).is_equal(12.5)
	assert_int(loaded.taxi_node).is_equal(76)
	assert_int(loaded.reputation).is_equal(55)
	assert_float(loaded.fuel).is_equal(3.25)
	assert_bool(loaded.stranded).is_false()
	assert_float(loaded.last_free_tow_at).is_equal(-INF)


func test_trip_keeps_elapsed_time_not_closed_time() -> void:
	# Se guardó 100 s después de aceptar; se abre mucho después.
	var data: Dictionary = _through_json(_snapshot().to_dict(1000.0))
	var loaded: GameSnapshot = GameSnapshot.from_dict(data, 50000.0)
	assert_int(loaded.trip.order.id).is_equal(7)
	assert_int(loaded.trip.order.destination).is_equal(20)
	assert_float(loaded.trip.order.pay.to_float()).is_equal_approx(68.0, 0.001)
	assert_int(loaded.trip.phase).is_equal(Trip.Phase.TO_DESTINATION)
	assert_float(loaded.trip.accepted_at).is_equal(49900.0)


func test_free_tow_time_and_stranded_are_kept() -> void:
	var shot: GameSnapshot = _snapshot()
	shot.trip = null
	shot.stranded = true
	shot.last_free_tow_at = 800.0
	var loaded: GameSnapshot = GameSnapshot.from_dict(_through_json(shot.to_dict(1000.0)), 0.0)
	assert_bool(loaded.stranded).is_true()
	assert_float(loaded.last_free_tow_at).is_equal(800.0)
	assert_object(loaded.trip).is_null()


func test_fleet_round_trip() -> void:
	var shot: GameSnapshot = _snapshot()
	shot.fleet_cars = 3
	shot.has_hired_before = true
	shot.drivers = [DriverRecord.new(30, 4.5, 60.0, true), DriverRecord.new(12)]
	var loaded: GameSnapshot = GameSnapshot.from_dict(_through_json(shot.to_dict(1000.0)), 0.0)
	assert_int(loaded.fleet_cars).is_equal(3)
	assert_bool(loaded.has_hired_before).is_true()
	assert_int(loaded.drivers.size()).is_equal(2)
	assert_int(loaded.drivers[0].node).is_equal(30)
	assert_float(loaded.drivers[0].debt).is_equal(4.5)
	assert_float(loaded.drivers[0].unpaid_s).is_equal(60.0)
	assert_bool(loaded.drivers[0].warned).is_true()
	assert_int(loaded.drivers[1].node).is_equal(12)


func test_no_driver_round_trip() -> void:
	var loaded: GameSnapshot = GameSnapshot.from_dict(
		_through_json(_snapshot().to_dict(1000.0)), 0.0
	)
	assert_array(loaded.drivers).is_empty()
	assert_int(loaded.fleet_cars).is_equal(0)


func test_bad_fleet_gives_null() -> void:
	var data: Dictionary = _through_json(_snapshot().to_dict(1000.0))
	data["fleet"]["cars"] = "dos"
	assert_object(GameSnapshot.from_dict(data, 0.0)).is_null()
	data["fleet"]["cars"] = 1
	data["fleet"]["drivers"] = [{"node": 3, "debt": "mucho", "unpaid_s": 0, "warned": false}]
	assert_object(GameSnapshot.from_dict(data, 0.0)).is_null()
	data["fleet"]["drivers"] = "nadie"
	assert_object(GameSnapshot.from_dict(data, 0.0)).is_null()


func test_missing_or_wrong_types_give_null() -> void:
	var data: Dictionary = _through_json(_snapshot().to_dict(1000.0))
	var no_money: Dictionary = data.duplicate(true)
	no_money.erase("money")
	assert_object(GameSnapshot.from_dict(no_money, 0.0)).is_null()
	var text_level: Dictionary = data.duplicate(true)
	text_level["level"] = "99"
	assert_object(GameSnapshot.from_dict(text_level, 0.0)).is_null()
	var bad_trip: Dictionary = data.duplicate(true)
	bad_trip["trip"]["phase"] = 9
	assert_object(GameSnapshot.from_dict(bad_trip, 0.0)).is_null()
	var trip_text: Dictionary = data.duplicate(true)
	trip_text["trip"] = "viaje"
	assert_object(GameSnapshot.from_dict(trip_text, 0.0)).is_null()
	assert_object(GameSnapshot.from_dict({}, 0.0)).is_null()


func test_car_wear_round_trip() -> void:
	var shot: GameSnapshot = _snapshot()
	shot.wear = 0.74
	shot.broken = true
	shot.car_id = "sedan"
	shot.rent_debt = 12.5
	var loaded: GameSnapshot = GameSnapshot.from_dict(_through_json(shot.to_dict(1000.0)), 0.0)
	assert_float(loaded.wear).is_equal(0.74)
	assert_bool(loaded.broken).is_true()
	assert_str(loaded.car_id).is_equal("sedan")
	assert_bool(loaded.car_owned).is_false()
	assert_float(loaded.rent_debt).is_equal(12.5)


func test_bad_car_gives_null() -> void:
	var data: Dictionary = _through_json(_snapshot().to_dict(1000.0))
	data["car"]["wear"] = "poco"
	assert_object(GameSnapshot.from_dict(data, 0.0)).is_null()
	data.erase("car")
	assert_object(GameSnapshot.from_dict(data, 0.0)).is_null()


func test_taxi_upgrades_round_trip() -> void:
	var shot: GameSnapshot = _snapshot()
	shot.taxi_upgrades = {"engine": 2, "tires": 1}
	var loaded: GameSnapshot = GameSnapshot.from_dict(_through_json(shot.to_dict(1000.0)), 0.0)
	assert_int(UpgradeTree.level_of(loaded.taxi_upgrades, "engine")).is_equal(2)
	assert_int(UpgradeTree.level_of(loaded.taxi_upgrades, "tires")).is_equal(1)


func test_missing_upgrades_give_null() -> void:
	var data: Dictionary = _through_json(_snapshot().to_dict(1000.0))
	data["car"].erase("upgrades")
	assert_object(GameSnapshot.from_dict(data, 0.0)).is_null()


func test_home_round_trip() -> void:
	var shot: GameSnapshot = _snapshot()
	shot.home_id = "flat"
	shot.owned_homes = ["flat", "villa"]
	shot.home_rent_debt = 3.5
	shot.home_upgrades = {"bed": 2}
	var loaded: GameSnapshot = GameSnapshot.from_dict(_through_json(shot.to_dict(1000.0)), 0.0)
	assert_str(loaded.home_id).is_equal("flat")
	assert_array(loaded.owned_homes).contains_exactly(["flat", "villa"])
	assert_float(loaded.home_rent_debt).is_equal(3.5)
	assert_int(UpgradeTree.level_of(loaded.home_upgrades, "bed")).is_equal(2)


func test_bad_home_gives_null() -> void:
	var data: Dictionary = _through_json(_snapshot().to_dict(1000.0))
	data["home"]["owned"] = [5]
	assert_object(GameSnapshot.from_dict(data, 0.0)).is_null()
	data.erase("home")
	assert_object(GameSnapshot.from_dict(data, 0.0)).is_null()


func test_prologue_mark_round_trip_and_bad_type() -> void:
	var shot: GameSnapshot = _snapshot()
	shot.prologue_seen = true
	var data: Dictionary = _through_json(shot.to_dict(1000.0))
	assert_bool(GameSnapshot.from_dict(data, 0.0).prologue_seen).is_true()
	data["story"]["prologue_seen"] = "sí"
	assert_object(GameSnapshot.from_dict(data, 0.0)).is_null()


func test_rival_score_round_trip_and_bad_type() -> void:
	var shot: GameSnapshot = _snapshot()
	shot.extra.rival_elapsed_s = 90.0
	shot.extra.rival_player_trips = 2
	shot.extra.rival_trips = 7
	var data: Dictionary = _through_json(shot.to_dict(1000.0))
	var loaded: GameSnapshot = GameSnapshot.from_dict(data, 0.0)
	assert_float(loaded.extra.rival_elapsed_s).is_equal(90.0)
	assert_int(loaded.extra.rival_player_trips).is_equal(2)
	assert_int(loaded.extra.rival_trips).is_equal(7)
	data["rival"]["rival_trips"] = "muchos"
	assert_object(GameSnapshot.from_dict(data, 0.0)).is_null()
	data.erase("rival")
	assert_object(GameSnapshot.from_dict(data, 0.0)).is_null()


func test_game_time_round_trip_and_bad_type() -> void:
	var shot: GameSnapshot = _snapshot()
	shot.extra.game_time_s = 4321.0
	var data: Dictionary = _through_json(shot.to_dict(1000.0))
	assert_float(GameSnapshot.from_dict(data, 0.0).extra.game_time_s).is_equal(4321.0)
	data["world"]["game_time_s"] = "tarde"
	assert_object(GameSnapshot.from_dict(data, 0.0)).is_null()


func test_rewards_round_trip_and_bad_type() -> void:
	var shot: GameSnapshot = _snapshot()
	shot.extra.daily_last_day = 20437
	shot.extra.daily_streak = 3
	shot.extra.gold_bars = 12
	var data: Dictionary = _through_json(shot.to_dict(1000.0))
	var loaded: GameSnapshot = GameSnapshot.from_dict(data, 0.0)
	assert_int(loaded.extra.daily_last_day).is_equal(20437)
	assert_int(loaded.extra.daily_streak).is_equal(3)
	assert_int(loaded.extra.gold_bars).is_equal(12)
	data["rewards"]["gold"] = null
	assert_object(GameSnapshot.from_dict(data, 0.0)).is_null()


func test_section_is_empty_when_missing_or_wrong() -> void:
	assert_dict(GameSnapshot.section({"a": {"b": 1}}, "a")).is_equal({"b": 1})
	assert_dict(GameSnapshot.section({"a": 3}, "a")).is_empty()
	assert_dict(GameSnapshot.section({}, "a")).is_empty()


func test_rival_company_trips_round_trip() -> void:
	var shot: GameSnapshot = _snapshot()
	shot.extra.rival_company_trips = PackedInt32Array([3, 1, 0])
	var data: Dictionary = _through_json(shot.to_dict(1000.0))
	var loaded: GameSnapshot = GameSnapshot.from_dict(data, 0.0)
	assert_array(Array(loaded.extra.rival_company_trips)).contains_exactly([3, 1, 0])
	data["rival"].erase("companies")
	assert_int(GameSnapshot.from_dict(data, 0.0).extra.rival_company_trips.size()).is_equal(0)
	data["rival"]["companies"] = [1, -2]
	assert_object(GameSnapshot.from_dict(data, 0.0)).is_null()


func test_hegemony_round_trip_and_old_saves() -> void:
	var shot: GameSnapshot = _snapshot()
	var standing: RivalStanding = RivalStanding.new()
	standing.days_without = 2
	shot.extra.rival_standings = [standing]
	shot.extra.city_won = true
	shot.extra.rival_shops = {"gas": 1}
	var data: Dictionary = _through_json(shot.to_dict(1000.0))
	var loaded: GameSnapshot = GameSnapshot.from_dict(data, 0.0)
	assert_int(loaded.extra.rival_standings[0].days_without).is_equal(2)
	assert_int(int(loaded.extra.rival_shops["gas"])).is_equal(1)
	assert_bool(loaded.extra.city_won).is_true()
	data.erase("hegemony")
	assert_array(GameSnapshot.from_dict(data, 0.0).extra.rival_standings).is_empty()
	data["hegemony"] = {"rivals": [{"days_without": "x"}], "elapsed_s": 0, "city_won": false}
	assert_object(GameSnapshot.from_dict(data, 0.0)).is_null()
