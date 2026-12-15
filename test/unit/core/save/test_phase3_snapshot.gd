extends GdUnitTestSuite
## Pruebas del guardado de la fase 3 en adelante (HU-55, HU-56, HU-61, HU-40): marcador por
## empresa rival, hegemonía y propiedades para arrendar. Aparte de test_game_snapshot.gd por el
## tope de funciones de gdlint.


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


func test_rentals_round_trip_and_old_saves() -> void:
	var shot: GameSnapshot = _snapshot()
	var property: RentalProperty = RentalProperty.new(500.0)
	property.vacant_days = 1
	shot.extra.rentals = {"loft": property}
	shot.extra.rentals_elapsed_s = 30.0
	var data: Dictionary = _through_json(shot.to_dict(1000.0))
	var loaded: GameSnapshot = GameSnapshot.from_dict(data, 0.0)
	assert_float(loaded.extra.rentals["loft"].value).is_equal(500.0)
	assert_float(loaded.extra.rentals_elapsed_s).is_equal(30.0)
	data.erase("rentals")
	assert_int(GameSnapshot.from_dict(data, 0.0).extra.rentals.size()).is_equal(0)
	data["rentals"] = {"owned": {"loft": {"value": -1}}, "elapsed_s": 0}
	assert_object(GameSnapshot.from_dict(data, 0.0)).is_null()


func test_family_round_trip_and_old_saves() -> void:
	var shot: GameSnapshot = _snapshot()
	shot.extra.late.rosa_last_visit_day = 4
	shot.extra.late.rosa_bonus_left_s = 90.0
	var data: Dictionary = _through_json(shot.to_dict(1000.0))
	var loaded: GameSnapshot = GameSnapshot.from_dict(data, 0.0)
	assert_int(loaded.extra.late.rosa_last_visit_day).is_equal(4)
	assert_float(loaded.extra.late.rosa_bonus_left_s).is_equal(90.0)
	data.erase("family")
	assert_int(GameSnapshot.from_dict(data, 0.0).extra.late.rosa_last_visit_day).is_equal(-1)
	data["family"] = {"last_visit_day": "x", "bonus_left_s": 0}
	assert_object(GameSnapshot.from_dict(data, 0.0)).is_null()


func test_tricks_round_trip_and_old_saves() -> void:
	var shot: GameSnapshot = _snapshot()
	shot.extra.late.rival_trick = RivalTrick.new(RivalTrick.Kind.LAWSUIT, 1, "fruit")
	shot.extra.late.closed_shops = {"gas": 2}
	var data: Dictionary = _through_json(shot.to_dict(1000.0))
	var loaded: GameSnapshot = GameSnapshot.from_dict(data, 0.0)
	assert_int(loaded.extra.late.rival_trick.kind).is_equal(RivalTrick.Kind.LAWSUIT)
	assert_int(loaded.extra.late.closed_shops["gas"]).is_equal(2)
	data.erase("tricks")
	assert_object(GameSnapshot.from_dict(data, 0.0).extra.late.rival_trick).is_null()
	data["tricks"] = {"pending": {"kind": 7}, "closed": {}}
	assert_object(GameSnapshot.from_dict(data, 0.0)).is_null()


func test_frozen_headquarters_round_trip() -> void:
	var shot: GameSnapshot = _snapshot()
	shot.extra.hq_frozen = true
	var data: Dictionary = _through_json(shot.to_dict(1000.0))
	assert_bool(GameSnapshot.from_dict(data, 0.0).extra.hq_frozen).is_true()
	(data["company"] as Dictionary).erase("hq_frozen")
	assert_bool(GameSnapshot.from_dict(data, 0.0).extra.hq_frozen).is_false()
	data["company"]["hq_frozen"] = "si"
	assert_object(GameSnapshot.from_dict(data, 0.0)).is_null()


func test_collection_round_trip_and_old_saves() -> void:
	var shot: GameSnapshot = _snapshot()
	shot.extra.late.collection_cars = ["compact", "own_taxi"]
	shot.extra.late.collection_sets = ["work"]
	shot.extra.late.collection_challenges = 3
	var data: Dictionary = _through_json(shot.to_dict(1000.0))
	var loaded: GameSnapshot = GameSnapshot.from_dict(data, 0.0)
	assert_array(loaded.extra.late.collection_cars).contains_exactly(["compact", "own_taxi"])
	assert_array(loaded.extra.late.collection_sets).contains_exactly(["work"])
	assert_int(loaded.extra.late.collection_challenges).is_equal(3)
	data.erase("collection")
	assert_array(GameSnapshot.from_dict(data, 0.0).extra.late.collection_cars).is_empty()
	data["collection"] = {"cars": [1], "sets": [], "challenges": 0}
	assert_object(GameSnapshot.from_dict(data, 0.0)).is_null()


func test_service_round_trip_and_bad_data() -> void:
	var shot: GameSnapshot = _snapshot()
	shot.extra.late.service_stars = 9
	shot.extra.late.service_count = 2
	var data: Dictionary = _through_json(shot.to_dict(1000.0))
	assert_int(GameSnapshot.from_dict(data, 0.0).extra.late.service_stars).is_equal(9)
	data["service"] = {"stars": 99, "count": 2}
	assert_int(GameSnapshot.from_dict(data, 0.0).extra.late.service_stars).is_equal(10)
	data["service"] = {"stars": "x", "count": 2}
	assert_object(GameSnapshot.from_dict(data, 0.0)).is_null()
