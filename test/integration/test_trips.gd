extends GdUnitTestSuite
## Integración: aceptar, rechazar y completar un viaje con el gestor Trips.

const START: float = 9000.0

var _clock: FakeClock
var _completed: Array[bool] = []


func before_test() -> void:
	Orders.set_process(false)
	Driving.set_process(false)
	_clock = FakeClock.new(START)
	Services.set_clock(_clock)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 77
	Orders.start(rng)
	Driving.place_taxi(World.taxi_start_node)
	Economy.start()
	Trips.start()
	_completed.clear()
	EventBus.trip_completed.connect(_on_completed)


func after_test() -> void:
	EventBus.trip_completed.disconnect(_on_completed)
	Services.set_clock(SystemClock.new())
	Orders.start(RandomNumberGenerator.new())
	Driving.place_taxi(World.taxi_start_node)
	Economy.start()
	Trips.start()
	Orders.set_process(true)
	Driving.set_process(true)


func _spawn_order() -> Order:
	_clock.advance(Config.get_float("orders", "spawn_interval_s"))
	return GameState.order_board.try_spawn(_clock.now_unix())


func test_accept_starts_trip_to_origin() -> void:
	var order: Order = _spawn_order()
	assert_bool(Trips.accept(order.id)).is_true()
	assert_bool(Trips.has_active_trip()).is_true()
	assert_int(GameState.active_trip.current_target()).is_equal(order.origin)
	# Carrera (HU-47): el pedido sigue en el tablero, marcado a nombre del jugador.
	assert_bool(GameState.order_board.is_claimed_by(order.id, Fleet.COMPANY)).is_true()
	assert_bool(Driving.is_driving() or GameState.taxi_node == order.origin).is_true()


func test_busy_taxi_cannot_accept_another_order() -> void:
	var first: Order = _spawn_order()
	var second: Order = _spawn_order()
	Trips.accept(first.id)
	var info: TripPreview = Trips.preview(second.id)
	assert_int(info.accept_check).is_equal(TripRules.AcceptCheck.BUSY)
	assert_bool(info.can_accept()).is_false()
	assert_bool(Trips.accept(second.id)).is_false()


func test_reject_removes_order_and_lowers_reputation() -> void:
	var order: Order = _spawn_order()
	var before_reputation: int = GameState.reputation
	assert_bool(Trips.reject(order.id)).is_true()
	assert_object(GameState.order_board.find(order.id)).is_null()
	assert_int(GameState.reputation).is_equal(before_reputation - 1)


func test_reputation_never_goes_below_zero() -> void:
	GameState.reputation = 0
	var order: Order = _spawn_order()
	Trips.reject(order.id)
	assert_int(GameState.reputation).is_equal(0)


func test_fuel_warning_when_tank_is_almost_empty() -> void:
	var order: Order = _spawn_order()
	GameState.fuel = 0.0
	assert_bool(Trips.preview(order.id).fuel_enough).is_false()
	GameState.fuel = Config.get_float("fuel", "tank_liters")
	assert_bool(Trips.preview(order.id).fuel_enough).is_true()


func test_free_drive_is_blocked_during_a_trip() -> void:
	var order: Order = _spawn_order()
	Trips.accept(order.id)
	assert_bool(Trips.request_free_drive(order.destination)).is_false()


func test_trip_goes_to_origin_then_destination_and_completes() -> void:
	var order: Order = _spawn_order()
	Trips.accept(order.id)
	_drive_until_done()
	assert_bool(Trips.has_active_trip()).is_false()
	assert_int(GameState.taxi_node).is_equal(order.destination)
	assert_array(_completed).contains_exactly([true])


func test_on_time_trip_pays_full_and_raises_reputation() -> void:
	GameState.money = BigNumber.zero()
	var order: Order = _spawn_order()
	var start_reputation: int = GameState.reputation
	Trips.accept(order.id)
	_drive_until_done()
	assert_float(GameState.money.to_float()).is_equal_approx(order.pay.to_float(), 0.001)
	assert_int(GameState.reputation).is_equal(start_reputation + 1)


func test_late_trip_pays_half_and_lowers_reputation() -> void:
	GameState.money = BigNumber.zero()
	var order: Order = _spawn_order()
	var start_reputation: int = GameState.reputation
	Trips.accept(order.id)
	_clock.advance(order.time_limit_s + 1.0)
	_drive_until_done()
	var ratio: float = Config.get_float("orders", "late_pay_ratio")
	assert_float(GameState.money.to_float()).is_equal_approx(order.pay.to_float() * ratio, 0.001)
	assert_int(GameState.reputation).is_equal(start_reputation - 1)
	assert_array(_completed).contains_exactly([false])


func test_reputation_never_goes_above_maximum() -> void:
	GameState.reputation = int(Config.get_float("reputation", "max"))
	var order: Order = _spawn_order()
	Trips.accept(order.id)
	_drive_until_done()
	assert_int(GameState.reputation).is_equal(int(Config.get_float("reputation", "max")))


func test_payment_is_announced_on_the_event_bus() -> void:
	var paid: Array[BigNumber] = []
	var listener: Callable = func(amount: BigNumber, _at: Vector2) -> void: paid.append(amount)
	EventBus.trip_paid.connect(listener)
	var order: Order = _spawn_order()
	Trips.accept(order.id)
	_drive_until_done()
	EventBus.trip_paid.disconnect(listener)
	assert_int(paid.size()).is_equal(1)
	assert_float(paid[0].to_float()).is_equal_approx(order.pay.to_float(), 0.001)


func _drive_until_done() -> void:
	for i: int in 2000:
		if not Trips.has_active_trip():
			return
		# Al llegar al origen hay que tocar "Recoger" (HU-59).
		Trips.pick_up_passenger()
		Driving.advance(0.1)


func _on_completed(_trip: Trip, on_time: bool) -> void:
	_completed.append(on_time)


func test_taxi_waits_at_pickup_until_the_player_picks_up() -> void:
	var order: Order = _spawn_order()
	Trips.accept(order.id)
	Driving.place_taxi(order.origin)
	EventBus.taxi_arrived.emit(order.origin)
	assert_int(GameState.active_trip.phase).is_equal(Trip.Phase.AT_PICKUP)
	assert_bool(Trips.pick_up_passenger()).is_true()
	assert_int(GameState.active_trip.phase).is_equal(Trip.Phase.TO_DESTINATION)
	assert_bool(GameState.active_trip.late_pickup).is_false()
	assert_bool(Trips.pick_up_passenger()).is_false()


func test_passenger_gets_in_alone_after_waiting_too_long() -> void:
	var order: Order = _spawn_order()
	Trips.accept(order.id)
	Driving.place_taxi(order.origin)
	EventBus.taxi_arrived.emit(order.origin)
	Trips.advance(Config.get_float("orders", "pickup_wait_s"))
	assert_int(GameState.active_trip.phase).is_equal(Trip.Phase.TO_DESTINATION)
	assert_bool(GameState.active_trip.late_pickup).is_true()
