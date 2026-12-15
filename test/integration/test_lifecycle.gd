extends GdUnitTestSuite
## Integración: pausa y vuelta del segundo plano (HU-17) con el gestor Lifecycle.

const START: float = 70000.0
const AWAY_S: float = 600.0
const RICH: float = 1000000.0

var _clock: FakeClock


func before_test() -> void:
	Orders.set_process(false)
	Driving.set_process(false)
	Simulation.set_process(false)
	_clock = FakeClock.new(START)
	Services.set_clock(_clock)
	_reset()


func after_test() -> void:
	Lifecycle.resume_at(START)
	Services.set_clock(SystemClock.new())
	Offline.set_rng(RandomNumberGenerator.new())
	_reset()
	Orders.set_process(true)
	Driving.set_process(true)
	Simulation.set_process(true)


func _reset() -> void:
	Orders.start(RandomNumberGenerator.new())
	Economy.start()
	Trips.start()
	Fleet.start()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 99
	Offline.set_rng(rng)


func _hire() -> void:
	GameState.money = BigNumber.from_float(RICH)
	var saved: Array[DriverRecord] = [DriverRecord.new(World.taxi_start_node)]
	Fleet.restore(1, true, saved)


func test_coming_back_pays_the_driver_work() -> void:
	_hire()
	Lifecycle.pause_at(START)
	assert_bool(Lifecycle.is_paused()).is_true()
	var net: float = Lifecycle.resume_at(START + AWAY_S)
	assert_float(net).is_greater(0.0)
	assert_bool(Lifecycle.is_paused()).is_false()


func test_short_pause_pays_nothing() -> void:
	_hire()
	Lifecycle.pause_at(START)
	assert_float(Lifecycle.resume_at(START + 30.0)).is_equal(0.0)
	assert_float(GameState.money.to_float()).is_equal(RICH)


func test_resume_without_pause_does_nothing() -> void:
	_hire()
	assert_float(Lifecycle.resume_at(START + AWAY_S)).is_equal(0.0)


func test_pause_does_not_make_the_ride_late() -> void:
	var order: Order = Order.new(1, 4, 9, 5)
	order.time_limit_s = 60.0
	GameState.active_trip = Trip.new(order, START)
	Lifecycle.pause_at(START + 10.0)
	Lifecycle.resume_at(START + 10.0 + AWAY_S)
	assert_bool(GameState.active_trip.is_late(START + AWAY_S + 60.0)).is_false()
	assert_bool(GameState.active_trip.is_late(START + AWAY_S + 61.0)).is_true()


func test_game_stays_in_portrait() -> void:
	var orientation: int = ProjectSettings.get_setting("display/window/handheld/orientation")
	assert_int(orientation).is_equal(DisplayServer.SCREEN_PORTRAIT)


func test_manual_pause_stops_the_game_until_resumed() -> void:
	var order: Order = Order.new(1, 4, 9, 5)
	order.time_limit_s = 60.0
	GameState.active_trip = Trip.new(order, START)
	_clock.advance(10.0)
	Lifecycle.pause_game()
	var paused_tree: bool = Lifecycle.get_tree().paused
	_clock.advance(AWAY_S)
	Lifecycle.resume_game()
	assert_bool(paused_tree).is_true()
	assert_bool(Lifecycle.get_tree().paused).is_false()
	assert_bool(Lifecycle.is_manually_paused()).is_false()
	assert_bool(GameState.active_trip.is_late(START + AWAY_S + 60.0)).is_false()
