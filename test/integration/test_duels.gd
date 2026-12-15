extends GdUnitTestSuite
## Integración: el duelo del capítulo 1 (HU-30) con Duels, Chapters, el tablero y los premios.

const START: float = 70000.0

var _clock: FakeClock
var _results: Array[bool] = []


func before_test() -> void:
	Orders.set_process(false)
	_clock = FakeClock.new(START)
	Services.set_clock(_clock)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 5
	Orders.start(rng)
	Economy.start()
	Rewards.start()
	Progress.restore(3, 0.0)
	Chapters.restore(0, Chapters.book().chapter(0).size(), 0)
	Duels.start()
	_results.clear()
	EventBus.duel_finished.connect(_on_finished)


func after_test() -> void:
	EventBus.duel_finished.disconnect(_on_finished)
	Duels.start()
	Trips.start()
	Chapters.start()
	Progress.start()
	Rewards.start()
	Economy.start()
	Services.set_clock(SystemClock.new())
	Orders.start(RandomNumberGenerator.new())
	Orders.set_process(true)


func _on_finished(won: bool, _chapter_index: int) -> void:
	_results.append(won)


func _normal_trips(count: int) -> void:
	for i: int in count:
		EventBus.trip_completed.emit(Trip.new(Order.new(900 + i, 0, 1, 1), START), true)


func _start_duel() -> Order:
	_normal_trips(Chapters.current().duel.after_trips)
	assert_bool(Duels.is_running()).is_true()
	var vip: Order = null
	for order: Order in GameState.order_board.visible_orders():
		if order.passenger_id == DuelRace.VIP_ID:
			vip = order
	return vip


func test_duel_starts_after_its_trips_with_a_vip_order() -> void:
	_normal_trips(2)
	assert_bool(Duels.is_running()).is_false()
	var vip: Order = _start_duel()
	assert_object(vip).is_not_null()
	assert_bool(vip.is_special()).is_true()
	assert_float(Duels.remaining()).is_greater_equal(Config.get_float("duel", "min_s"))


func test_winning_pays_big_and_closes_the_chapter() -> void:
	var vip: Order = _start_duel()
	var gold: int = Rewards.gold()
	var trip: Trip = Trip.new(vip, START)
	EventBus.trip_at_pickup.emit(trip)
	assert_bool(Duels.has_vip()).is_true()
	EventBus.trip_completed.emit(trip, true)
	assert_array(_results).is_equal([true])
	assert_int(Rewards.gold()).is_equal(gold + Chapters.book().chapter(0).duel.reward.gold)
	assert_int(GameState.chapter_index).is_equal(1)


func test_salgado_arriving_first_loses_and_allows_a_rematch() -> void:
	var vip: Order = _start_duel()
	EventBus.sim_ticked.emit(Duels.remaining() + 1.0)
	assert_array(_results).is_equal([false])
	assert_object(GameState.order_board.find(vip.id)).is_null()
	assert_int(GameState.chapter_index).is_equal(0)
	assert_int(GameState.chapter_trips).is_equal(0)
	_start_duel()
	assert_bool(Duels.is_running()).is_true()


func test_late_delivery_loses() -> void:
	var vip: Order = _start_duel()
	var trip: Trip = Trip.new(vip, START)
	EventBus.trip_at_pickup.emit(trip)
	EventBus.trip_completed.emit(trip, false)
	assert_array(_results).is_equal([false])
	assert_int(GameState.chapter_index).is_equal(0)
