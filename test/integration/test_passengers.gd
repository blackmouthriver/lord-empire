extends GdUnitTestSuite
## Integración: pasajeros recurrentes (HU-28) con el gestor Passengers, el tablero y los premios.

const START: float = 70000.0

var _clock: FakeClock
var _done: Array[String] = []


func before_test() -> void:
	Orders.set_process(false)
	_clock = FakeClock.new(START)
	Services.set_clock(_clock)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 8
	Orders.start(rng)
	Economy.start()
	Progress.restore(2, 0.0)
	Rewards.start()
	Passengers.start()
	_done.clear()
	EventBus.passenger_trip_done.connect(_on_done)


func after_test() -> void:
	EventBus.passenger_trip_done.disconnect(_on_done)
	Services.set_clock(SystemClock.new())
	Progress.start()
	Passengers.start()
	Economy.start()
	Orders.start(RandomNumberGenerator.new())
	Orders.set_process(true)


func _on_done(id: String, step: int, _reward: Reward) -> void:
	_done.append("%s:%d" % [id, step])


func _complete(order: Order) -> void:
	EventBus.trip_completed.emit(Trip.new(order, START), true)


func _normal_trips(count: int) -> void:
	for i: int in count:
		_complete(Order.new(100 + i, 0, 1, 1))


func _special_on_board() -> Order:
	for order: Order in GameState.order_board.visible_orders():
		if order.is_special():
			return order
	return null


func test_special_order_after_some_trips() -> void:
	var between: int = int(Config.get_float("passengers", "trips_between"))
	_normal_trips(between - 1)
	assert_object(_special_on_board()).is_null()
	_normal_trips(1)
	var special: Order = _special_on_board()
	assert_object(special).is_not_null()
	assert_str(special.passenger_id).is_equal("aurelio")
	assert_int(special.story_step).is_equal(0)
	# Solo uno a la vez.
	_normal_trips(between)
	var count: int = 0
	for order: Order in GameState.order_board.visible_orders():
		count += 1 if order.is_special() else 0
	assert_int(count).is_equal(1)


func test_not_before_the_unlock_level() -> void:
	Progress.restore(1, 0.0)
	_normal_trips(int(Config.get_float("passengers", "trips_between")))
	assert_object(_special_on_board()).is_null()


func test_finishing_a_special_trip_advances_and_pays() -> void:
	_normal_trips(int(Config.get_float("passengers", "trips_between")))
	var special: Order = _special_on_board()
	var before: float = GameState.money.to_float()
	_complete(special)
	assert_array(_done).contains_exactly(["aurelio:0"])
	assert_int(Passengers.done("aurelio")).is_equal(1)
	assert_float(GameState.money.to_float()).is_greater(before)
	assert_int(GameState.trips_since_special).is_equal(0)
	assert_str(Passengers.passenger_name(special)).is_equal(tr("PASSENGER_AURELIO"))


func test_saved_and_bad_progress_resets() -> void:
	SaveGame.set_storage(MemorySaveStorage.new())
	Passengers.restore({"aurelio": 2}, 3)
	assert_bool(SaveGame.save_game()).is_true()
	Passengers.start()
	SaveGame.load_game()
	SaveGame.set_storage(FileSaveStorage.new())
	assert_int(Passengers.done("aurelio")).is_equal(2)
	assert_int(GameState.trips_since_special).is_equal(3)
	Passengers.restore({"aurelio": 99}, 0)
	assert_int(Passengers.done("aurelio")).is_equal(0)
