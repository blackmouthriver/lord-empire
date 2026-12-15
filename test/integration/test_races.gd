extends GdUnitTestSuite
## Integración (HU-47): pasajero en disputa. Ir por un pedido solo lo marca; lo recoge quien
## llega primero y el que pierde queda libre sin castigo.

const START: float = 9000.0

var _clock: FakeClock
var _lost: Array[Order] = []
var _taken: Array[String] = []


func before_test() -> void:
	Orders.set_process(false)
	Driving.set_process(false)
	_clock = FakeClock.new(START)
	Services.set_clock(_clock)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 47
	Orders.start(rng)
	Driving.place_taxi(World.taxi_start_node)
	Economy.start()
	Trips.start()
	_lost.clear()
	_taken.clear()
	EventBus.race_lost.connect(_on_race_lost)
	EventBus.order_taken.connect(_on_order_taken)


func after_test() -> void:
	EventBus.race_lost.disconnect(_on_race_lost)
	EventBus.order_taken.disconnect(_on_order_taken)
	Services.set_clock(SystemClock.new())
	Fleet.start()
	Garage.start()
	Orders.start(RandomNumberGenerator.new())
	Driving.place_taxi(World.taxi_start_node)
	Economy.start()
	Trips.start()
	Orders.set_process(true)
	Driving.set_process(true)
	GameState.has_hired_before = false


func _on_race_lost(order: Order) -> void:
	_lost.append(order)


func _on_order_taken(_order: Order, company: String, contested: bool) -> void:
	_taken.append("%s:%s" % [company, contested])


func _spawn_order() -> Order:
	_clock.advance(Config.get_float("orders", "spawn_interval_s"))
	return GameState.order_board.try_spawn(_clock.now_unix())


func test_rival_first_to_pickup_wins_and_player_loses_without_penalty() -> void:
	var order: Order = _spawn_order()
	var reputation: int = GameState.reputation
	assert_bool(Trips.accept(order.id)).is_true()
	var board: OrderBoard = GameState.order_board
	assert_bool(board.claim(order.id, Rivals.COMPANY)).is_true()
	assert_bool(board.is_contested(order.id)).is_true()
	assert_bool(Orders.take(order.id, Rivals.COMPANY)).is_true()
	assert_bool(Trips.has_active_trip()).is_false()
	assert_int(_lost.size()).is_equal(1)
	assert_int(GameState.reputation).is_equal(reputation)
	assert_array(_taken).contains_exactly([Rivals.COMPANY + ":true"])


func test_player_first_to_pickup_takes_the_passenger() -> void:
	var order: Order = _spawn_order()
	assert_bool(Trips.accept(order.id)).is_true()
	GameState.order_board.claim(order.id, Rivals.COMPANY)
	Driving.place_taxi(order.origin)
	EventBus.taxi_arrived.emit(order.origin)
	assert_int(GameState.active_trip.phase).is_equal(Trip.Phase.TO_DESTINATION)
	assert_object(GameState.order_board.find(order.id)).is_null()
	assert_array(_taken).contains_exactly(["player:true"])
	assert_bool(Orders.take(order.id, Rivals.COMPANY)).is_false()
	assert_int(_lost.size()).is_equal(0)


func test_failed_trip_releases_the_claim() -> void:
	var order: Order = _spawn_order()
	Trips.accept(order.id)
	Trips.cancel_active_trip()
	assert_bool(GameState.order_board.is_claimed_by(order.id, Fleet.COMPANY)).is_false()


func test_player_cannot_accept_an_order_its_fleet_goes_for() -> void:
	var order: Order = _spawn_order()
	GameState.order_board.claim(order.id, Fleet.COMPANY)
	assert_bool(Trips.accept(order.id)).is_false()


func test_fleet_driver_loses_race_and_is_free_again() -> void:
	Garage.restore("own", true, 0.0, 0.0, false)
	GameState.has_hired_before = true
	GameState.add_money(BigNumber.from_float(100000.0))
	assert_bool(Fleet.buy_car()).is_true()
	assert_bool(Fleet.hire_driver()).is_true()
	var driver: FleetDriver = GameState.drivers[0]
	var agent: DriverAgent = driver.agent
	assert_bool(agent.race_mode).is_true()
	var order: Order = _spawn_order()
	agent.decide_in = 0.0
	Fleet.advance(0.1)
	assert_object(agent.job).is_not_null()
	var target: Order = agent.job.order
	assert_bool(GameState.order_board.is_claimed_by(target.id, Fleet.COMPANY)).is_true()
	assert_object(GameState.order_board.find(order.id)).is_not_null()
	Orders.take(target.id, Rivals.COMPANY)
	Fleet.advance(agent.job.pickup_s + 0.1)
	assert_object(agent.job).is_null()
	assert_object(driver.walker).is_null()
	assert_int(agent.node).is_equal(target.origin)
