extends GdUnitTestSuite
## Integración (HU-58): los viajes se califican, la calificación mueve la reputación y el
## perfil guarda el promedio.


func before_test() -> void:
	Ratings.start()
	Garage.start()
	GameState.reputation = 50


func after_test() -> void:
	Ratings.start()
	Garage.start()
	Trips.start()


func _trip() -> Trip:
	return Trip.new(Order.new(1, 0, 1, 1), 0.0)


func test_comfortable_on_time_trip_raises_reputation() -> void:
	GameState.car_id = "executive"
	var rating: ServiceRating = Ratings.rate_player(_trip(), true, false)
	assert_int(rating.stars).is_equal(5)
	assert_int(GameState.reputation).is_greater(50)


func test_basic_taxi_without_upgrades_rates_lower() -> void:
	GameState.car_id = "compact"
	assert_int(Ratings.rate_player(_trip(), true, false).stars).is_equal(4)
	GameState.car_id = "own"
	GameState.car_owned = true
	assert_int(Ratings.comfort()).is_equal(0)
	GameState.taxi_upgrades = {"engine": 2, "tires": 1}
	assert_int(Ratings.comfort()).is_equal(1)
	GameState.car_owned = false
	GameState.taxi_upgrades = {}


func test_late_pickup_and_running_out_of_fuel_lower_reputation() -> void:
	GameState.car_id = "executive"
	var trip: Trip = _trip()
	trip.late_pickup = true
	Ratings.rate_player(trip, true, false)
	assert_int(GameState.reputation).is_less(50)
	var before: int = GameState.reputation
	assert_int(Ratings.rate_player(_trip(), true, true).stars).is_equal(1)
	assert_int(GameState.reputation).is_less(before)


func test_average_counts_player_and_fleet_trips() -> void:
	GameState.car_id = "executive"
	Ratings.rate_player(_trip(), true, false)
	Ratings.rate_fleet_trip(0)
	assert_int(GameState.service_count).is_equal(2)
	assert_float(Ratings.average()).is_less(5.0)


func test_ratings_are_saved() -> void:
	SaveGame.set_storage(MemorySaveStorage.new())
	Ratings.rate_fleet_trip(2)
	assert_bool(SaveGame.save_game()).is_true()
	Ratings.start()
	SaveGame.load_game()
	assert_int(GameState.service_count).is_equal(1)
