extends GdUnitTestSuite
## Integración: agencia de alquiler y renta del taxi (HU-18) con el gestor Garage.

const START: float = 80000.0

var _clock: FakeClock
var _rented: Array[String] = []


func before_test() -> void:
	Orders.set_process(false)
	Driving.set_process(false)
	Simulation.set_process(false)
	_clock = FakeClock.new(START)
	Services.set_clock(_clock)
	_reset()
	Shops.start()
	_rented.clear()
	EventBus.car_rented.connect(_on_rented)
	# Sin renta de vivienda (HU-21): la prueba mide solo su propio dinero.
	var first: String = Housing.catalog().first().id
	var owned: Array[String] = [first]
	Housing.restore(first, owned, 0.0, {})


func after_test() -> void:
	Housing.start()
	EventBus.car_rented.disconnect(_on_rented)
	Services.set_clock(SystemClock.new())
	_reset()
	Orders.set_process(true)
	Driving.set_process(true)
	Simulation.set_process(true)


func _reset() -> void:
	Orders.start(RandomNumberGenerator.new())
	Driving.place_taxi(World.taxi_start_node)
	Garage.start()
	Economy.start()
	Zones.start()
	Trips.start()


func _on_rented(car_id: String) -> void:
	_rented.append(car_id)


func _cars() -> Array[CarSpec]:
	return Garage.catalog().cars()


func test_new_game_has_no_car_and_four_to_choose() -> void:
	assert_bool(Garage.has_car()).is_false()
	assert_int(_cars().size()).is_equal(4)
	for i: int in range(1, _cars().size()):
		assert_bool(_cars()[i].rent_per_minute > _cars()[i - 1].rent_per_minute).is_true()


func test_start_budget_rents_only_the_cheapest() -> void:
	for i: int in range(1, _cars().size()):
		assert_int(Garage.check_rent(_cars()[i].id)).is_equal(CarCatalog.RentCheck.NO_MONEY)
	var cheapest: CarSpec = _cars()[0]
	assert_bool(Garage.rent(cheapest.id)).is_true()
	assert_str(GameState.car_id).is_equal(cheapest.id)
	assert_float(GameState.money.to_float()).is_equal(
		Config.get_float("economy", "start_money") - cheapest.entry_fee
	)
	assert_array(_rented).contains_exactly([cheapest.id])


func test_rent_is_charged_while_playing() -> void:
	var cheapest: CarSpec = _cars()[0]
	Garage.rent(cheapest.id)
	GameState.money = BigNumber.from_float(1000.0)
	EventBus.sim_ticked.emit(60.0)
	assert_float(GameState.money.to_float()).is_equal_approx(
		1000.0 - cheapest.rent_per_minute, 0.001
	)


func test_unpaid_rent_becomes_debt_and_blocks_switching() -> void:
	Garage.rent(_cars()[0].id)
	GameState.money = BigNumber.zero()
	EventBus.sim_ticked.emit(60.0)
	assert_float(GameState.rent_debt).is_equal_approx(_cars()[0].rent_per_minute, 0.001)
	GameState.money = BigNumber.from_float(5000.0)
	assert_int(Garage.check_rent(_cars()[1].id)).is_equal(CarCatalog.RentCheck.IN_DEBT)
	EventBus.sim_ticked.emit(0.0)
	assert_float(GameState.rent_debt).is_equal(0.0)
	assert_int(Garage.check_rent(_cars()[1].id)).is_equal(CarCatalog.RentCheck.OK)


func test_better_car_drives_faster_and_holds_more_fuel() -> void:
	GameState.money = BigNumber.from_float(10000.0)
	var best: CarSpec = _cars()[_cars().size() - 1]
	GameState.wear = 0.5
	assert_bool(Garage.rent(best.id)).is_true()
	assert_float(Garage.current_spec().seconds_per_unit).is_equal(best.seconds_per_unit)
	assert_float(GameState.fuel).is_equal(best.tank_liters)
	assert_float(GameState.wear).is_equal(0.0)


func test_cannot_switch_car_during_a_ride() -> void:
	GameState.money = BigNumber.from_float(10000.0)
	Garage.rent(_cars()[0].id)
	GameState.active_trip = Trip.new(Order.new(1, 4, 9, 5), START)
	assert_bool(Garage.rent(_cars()[1].id)).is_false()
