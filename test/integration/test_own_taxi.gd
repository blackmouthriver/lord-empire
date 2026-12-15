extends GdUnitTestSuite
## Integración: comprar el taxi propio y devolver el alquilado (HU-19) con Garage y Fleet.

const START: float = 90000.0

var _clock: FakeClock
var _bought: int = 0


func before_test() -> void:
	Orders.set_process(false)
	Driving.set_process(false)
	Simulation.set_process(false)
	_clock = FakeClock.new(START)
	Services.set_clock(_clock)
	_reset()
	Garage.rent(Garage.catalog().cheapest().id)
	_bought = 0
	EventBus.own_taxi_bought.connect(_on_bought)
	# Sin renta de vivienda (HU-21): la prueba mide solo su propio dinero.
	var first: String = Housing.catalog().first().id
	var owned: Array[String] = [first]
	Housing.restore(first, owned, 0.0, {})


func after_test() -> void:
	Housing.start()
	EventBus.own_taxi_bought.disconnect(_on_bought)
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
	Fleet.start()


func _on_bought() -> void:
	_bought += 1


func _cost() -> float:
	return Config.get_float("own_taxi", "cost")


func test_buying_own_taxi_ends_the_rent() -> void:
	GameState.money = BigNumber.from_float(_cost() + 100.0)
	GameState.wear = 0.6
	assert_bool(Garage.buy_own_taxi()).is_true()
	assert_bool(GameState.car_owned).is_true()
	assert_float(GameState.money.to_float()).is_equal_approx(100.0, 0.001)
	assert_float(GameState.wear).is_equal(0.0)
	assert_int(_bought).is_equal(1)
	EventBus.sim_ticked.emit(60.0)
	assert_float(GameState.money.to_float()).is_equal_approx(100.0, 0.001)


func test_own_taxi_is_like_the_cheapest_rental() -> void:
	GameState.money = BigNumber.from_float(_cost())
	Garage.buy_own_taxi()
	var cheapest: CarSpec = Garage.catalog().cheapest()
	assert_float(Garage.current_spec().seconds_per_unit).is_equal(cheapest.seconds_per_unit)
	assert_float(Garage.current_spec().tank_liters).is_equal(cheapest.tank_liters)
	assert_float(Garage.current_spec().rent_per_minute).is_equal(0.0)


func test_cannot_buy_without_money_or_with_debt() -> void:
	GameState.money = BigNumber.from_float(_cost() - 1.0)
	assert_bool(Garage.buy_own_taxi()).is_false()
	GameState.money = BigNumber.from_float(_cost() * 2.0)
	GameState.rent_debt = 5.0
	assert_bool(Garage.buy_own_taxi()).is_false()
	assert_bool(GameState.car_owned).is_false()


func test_own_taxi_still_wears_out() -> void:
	GameState.money = BigNumber.from_float(_cost())
	Garage.buy_own_taxi()
	var order: Order = Order.new(1, World.taxi_start_node, World.taxi_start_node, 0)
	EventBus.trip_completed.emit(Trip.new(order, START), true)
	assert_float(GameState.wear).is_greater(0.0)


func test_owner_cannot_go_back_to_renting() -> void:
	GameState.money = BigNumber.from_float(_cost() * 10.0)
	Garage.buy_own_taxi()
	assert_bool(Garage.rent(Garage.catalog().cars()[1].id)).is_false()


func test_own_taxi_unlocks_fleet_cars() -> void:
	var second: float = Config.get_float("fleet", "second_car_cost")
	GameState.money = BigNumber.from_float(_cost() + second)
	assert_bool(Fleet.can_buy_car()).is_false()
	Garage.buy_own_taxi()
	assert_bool(Fleet.can_buy_car()).is_true()


func test_block_key_says_what_is_missing() -> void:
	GameState.money = BigNumber.from_float(_cost() - 1.0)
	assert_str(Garage.own_taxi_block_key()).is_equal("CAR_BUY_BLOCK_MONEY")
	GameState.money = BigNumber.from_float(_cost() * 2.0)
	GameState.rent_debt = 5.0
	assert_str(Garage.own_taxi_block_key()).is_equal("CAR_BUY_BLOCK_DEBT")
	GameState.rent_debt = 0.0
	assert_str(Garage.own_taxi_block_key()).is_empty()
	assert_bool(Garage.buy_own_taxi()).is_true()
	assert_str(Garage.own_taxi_block_key()).is_equal("CAR_BUY_BLOCK_NO_RENTAL")
