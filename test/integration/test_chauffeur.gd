extends GdUnitTestSuite
## Integración (HU-54): al crecer, un conductor maneja el taxi del jugador y el jugador puede
## volver a manejar cuando quiera.


func before_test() -> void:
	Economy.start()
	Fleet.start()
	Company.start()
	Shops.start()
	Driving.place_taxi(World.taxi_start_node)
	GameState.active_trip = null
	Garage.restore("own", true, 0.0, 0.0, false)
	GameState.add_money(BigNumber.from_float(1e6))
	Progress.restore(_unlock_level(), 0.0)
	for i: int in Chauffeur.rules().min_drivers:
		assert_bool(Fleet.buy_car()).is_true()
		assert_bool(Fleet.hire_driver()).is_true()


func after_test() -> void:
	Garage.start()
	Fleet.start()
	Economy.start()
	Progress.start()
	GameState.has_hired_before = false


func test_locked_until_stage_and_drivers() -> void:
	Progress.restore(1, 0.0)
	assert_bool(Chauffeur.is_unlocked()).is_false()
	assert_bool(Chauffeur.assign()).is_false()
	Progress.restore(_unlock_level(), 0.0)
	Fleet.fire_driver(0)
	assert_bool(Chauffeur.is_unlocked()).is_false()


func test_driver_takes_the_taxi_and_player_cannot_drive() -> void:
	var events: Array[bool] = []
	var listen: Callable = func(active: bool) -> void: events.append(active)
	EventBus.chauffeur_changed.connect(listen)
	assert_bool(Chauffeur.assign()).is_true()
	EventBus.chauffeur_changed.disconnect(listen)
	assert_array(events).contains_exactly([true])
	assert_bool(Chauffeur.has_driver()).is_true()
	# Su carro de la flotilla queda libre para contratar a otro.
	assert_bool(Fleet.can_hire()).is_true()
	assert_bool(Driving.request_drive_to(World.taxi_start_node + 1)).is_false()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 54
	Orders.start(rng)
	var order: Order = GameState.order_board.try_spawn(Services.clock.now_unix() + 60.0)
	assert_object(order).is_not_null()
	assert_int(Trips.preview(order.id).accept_check).is_equal(TripRules.AcceptCheck.CHAUFFEUR)
	assert_bool(Trips.accept(order.id)).is_false()
	Orders.start(RandomNumberGenerator.new())


func test_cannot_hand_over_during_a_trip_or_a_rented_taxi() -> void:
	GameState.active_trip = Trip.new(Order.new(1, 0, 1, 1), 0.0)
	assert_bool(Chauffeur.can_assign()).is_false()
	GameState.active_trip = null
	Garage.restore("compact", false, 0.0, 0.0, false)
	assert_bool(Chauffeur.can_assign()).is_false()


func test_taking_the_wheel_back_uses_a_free_car_or_rests() -> void:
	assert_bool(Chauffeur.assign()).is_true()
	var index: int = Chauffeur.driver_index()
	assert_bool(Chauffeur.take_wheel()).is_true()
	assert_int(GameState.drivers[index].seat).is_equal(ChauffeurRules.Seat.FLEET)
	assert_bool(Chauffeur.take_wheel()).is_false()
	# Con todos los carros ocupados, al volver el jugador su conductor espera en el garaje.
	assert_bool(Chauffeur.assign()).is_true()
	assert_bool(Fleet.hire_driver()).is_true()
	assert_bool(Chauffeur.take_wheel()).is_true()
	assert_int(Chauffeur.resting_drivers()).is_equal(1)
	var resting: FleetDriver = GameState.drivers[index]
	assert_bool(resting.works()).is_false()
	var debt: float = resting.contract.debt
	var money: float = GameState.money.to_float()
	Fleet.advance(60.0)
	assert_float(resting.contract.debt).is_equal(debt)
	assert_float(GameState.money.to_float()).is_less(money)
	# Con un carro nuevo vuelve a trabajar; y es el primero en tomar el taxi del jugador.
	assert_bool(Fleet.buy_car()).is_true()
	assert_int(Chauffeur.resting_drivers()).is_equal(0)


func test_resting_driver_goes_first_to_the_taxi() -> void:
	assert_bool(Chauffeur.assign()).is_true()
	var index: int = Chauffeur.driver_index()
	assert_bool(Fleet.hire_driver()).is_true()
	assert_bool(Chauffeur.take_wheel()).is_true()
	assert_bool(Chauffeur.assign()).is_true()
	assert_int(Chauffeur.driver_index()).is_equal(index)


func test_seats_are_saved() -> void:
	assert_bool(Chauffeur.assign()).is_true()
	var index: int = Chauffeur.driver_index()
	var saved: Array[DriverRecord] = Fleet.records()
	Fleet.restore(GameState.fleet_cars, true, saved)
	assert_int(Chauffeur.driver_index()).is_equal(index)
	assert_int(Fleet.driver_count()).is_equal(saved.size())


func test_firing_the_chauffeur_gives_the_wheel_back() -> void:
	assert_bool(Chauffeur.assign()).is_true()
	var events: Array[bool] = []
	var listen: Callable = func(active: bool) -> void: events.append(active)
	EventBus.chauffeur_changed.connect(listen)
	Fleet.fire_driver(Chauffeur.driver_index())
	EventBus.chauffeur_changed.disconnect(listen)
	assert_array(events).contains_exactly([false])
	assert_bool(Chauffeur.has_driver()).is_false()


func _unlock_level() -> int:
	return Config.get_int_array("career", "stage_levels")[Chauffeur.rules().min_stage]
