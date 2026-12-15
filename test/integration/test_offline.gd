extends GdUnitTestSuite
## Integración: ganancias offline (HU-12) con el gestor Offline, Fleet y SaveGame.

const START: float = 50000.0
const HOUR_S: float = 3600.0
const SEED: int = 777
const RICH: float = 1000000.0

var _clock: FakeClock
var _earned: Array[Array] = []


func before_test() -> void:
	Orders.set_process(false)
	Driving.set_process(false)
	Simulation.set_process(false)
	_clock = FakeClock.new(START)
	Services.set_clock(_clock)
	_reset()
	_earned.clear()
	EventBus.offline_earned.connect(_on_earned)


func after_test() -> void:
	EventBus.offline_earned.disconnect(_on_earned)
	SaveGame.set_autosave(false)
	SaveGame.set_storage(FileSaveStorage.new())
	Services.set_clock(SystemClock.new())
	Offline.set_rng(RandomNumberGenerator.new())
	_reset()
	GameState.player_name = ""
	Orders.set_process(true)
	Driving.set_process(true)
	Simulation.set_process(true)


func _reset() -> void:
	Orders.start(RandomNumberGenerator.new())
	Driving.place_taxi(World.taxi_start_node)
	Economy.start()
	Trips.start()
	Progress.start()
	Fleet.start()
	Offline.set_rng(_seeded())


func _seeded() -> RandomNumberGenerator:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = SEED
	return rng


func _hire_with_money(money: float) -> void:
	GameState.money = BigNumber.from_float(money)
	var grace_s: float = Config.get_float("driver", "grace_hours") * HOUR_S
	var contract: DriverContract = DriverContract.new(Fleet.salary_per_hour(), grace_s)
	Fleet.restore(true, true, contract, World.taxi_start_node)


func _on_earned(net: float, seconds: float) -> void:
	_earned.append([net, seconds])


func test_driver_earns_while_away() -> void:
	_hire_with_money(RICH)
	var net: float = Offline.catch_up(START, START + HOUR_S)
	assert_float(net).is_greater(0.0)
	assert_float(GameState.money.to_float()).is_equal_approx(RICH + net, 0.01)
	assert_int(_earned.size()).is_equal(1)
	assert_float(_earned[0][1] as float).is_equal(HOUR_S)


func test_nothing_without_driver() -> void:
	GameState.money = BigNumber.from_float(RICH)
	assert_float(Offline.catch_up(START, START + HOUR_S)).is_equal(0.0)
	assert_int(_earned.size()).is_equal(0)


func test_pays_at_most_max_hours() -> void:
	_hire_with_money(RICH)
	Offline.catch_up(START, START + 10.0 * HOUR_S)
	var max_s: float = Config.get_float("economy", "offline_max_hours") * HOUR_S
	assert_float(_earned[0][1] as float).is_equal(max_s)


func test_clock_going_back_pays_nothing() -> void:
	_hire_with_money(RICH)
	assert_float(Offline.catch_up(START, START - HOUR_S)).is_equal(0.0)
	assert_float(GameState.money.to_float()).is_equal(RICH)
	assert_int(_earned.size()).is_equal(0)


func test_short_absence_pays_nothing() -> void:
	_hire_with_money(RICH)
	var min_s: float = Config.get_float("economy", "offline_min_seconds")
	assert_float(Offline.catch_up(START, START + min_s - 1.0)).is_equal(0.0)
	assert_int(_earned.size()).is_equal(0)


func test_offline_matches_active_play_within_five_percent() -> void:
	var tick_s: float = 1.0 / Config.get_float("sim", "ticks_per_second")
	_hire_with_money(RICH)
	var active: float = Offline.simulate(START, HOUR_S, tick_s)
	_reset()
	_hire_with_money(RICH)
	var offline: float = Offline.simulate(
		START, HOUR_S, Config.get_float("economy", "offline_step_s")
	)
	assert_float(active).is_greater(0.0)
	assert_float(absf(offline - active) / active).is_less_equal(0.05)


func test_loading_a_save_pays_the_time_away() -> void:
	SaveGame.set_storage(MemorySaveStorage.new())
	Profile.confirm_name("Mateo Rivas")
	_hire_with_money(RICH)
	assert_bool(SaveGame.save_game()).is_true()
	_reset()
	_clock.advance(HOUR_S)
	assert_int(SaveGame.load_game()).is_equal(SaveGame.LoadOutcome.LOADED)
	assert_int(_earned.size()).is_equal(1)
	assert_float(GameState.money.to_float()).is_greater(RICH)
