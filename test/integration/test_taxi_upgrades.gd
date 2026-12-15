extends GdUnitTestSuite
## Integración: mejoras del taxi propio (HU-20) con Workshop y Garage.

const START: float = 90000.0
const RICH: float = 1.0e6

var _clock: FakeClock
var _upgraded: Array[String] = []


func before_test() -> void:
	Orders.set_process(false)
	Driving.set_process(false)
	Simulation.set_process(false)
	_clock = FakeClock.new(START)
	Services.set_clock(_clock)
	_reset()
	_upgraded.clear()
	EventBus.taxi_upgraded.connect(_on_upgraded)


func after_test() -> void:
	EventBus.taxi_upgraded.disconnect(_on_upgraded)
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
	Trips.start()
	Fleet.start()


func _own_taxi() -> void:
	Garage.restore("own", true, 0.0, 0.0, false)
	GameState.money = BigNumber.from_float(RICH)


func _on_upgraded(track_id: String, level: int) -> void:
	_upgraded.append("%s:%d" % [track_id, level])


func test_rented_taxi_has_no_upgrades() -> void:
	Garage.rent(Garage.catalog().cheapest().id)
	GameState.money = BigNumber.from_float(RICH)
	assert_int(Workshop.check_upgrade("engine")).is_equal(UpgradeTree.Check.LOCKED)
	assert_bool(Workshop.buy_upgrade("engine")).is_false()


func test_engine_upgrade_makes_the_taxi_faster() -> void:
	_own_taxi()
	var before: float = Garage.current_spec().seconds_per_unit
	var cost: float = Workshop.upgrade_cost("engine").to_float()
	assert_bool(Workshop.buy_upgrade("engine")).is_true()
	assert_float(Garage.current_spec().seconds_per_unit).is_less(before)
	assert_float(GameState.money.to_float()).is_equal_approx(RICH - cost, 0.01)
	assert_int(Workshop.upgrade_level("engine")).is_equal(1)
	assert_array(_upgraded).contains_exactly(["engine:1"])


func test_each_upgrade_needs_the_previous_one() -> void:
	_own_taxi()
	assert_int(Workshop.check_upgrade("tank")).is_equal(UpgradeTree.Check.LOCKED)
	assert_bool(Workshop.buy_upgrade("engine")).is_true()
	assert_bool(Workshop.buy_upgrade("tank")).is_false()
	assert_bool(Workshop.buy_upgrade("economy")).is_true()
	var tank_before: float = Garage.current_spec().tank_liters
	assert_bool(Workshop.buy_upgrade("tank")).is_true()
	assert_float(Garage.current_spec().tank_liters).is_greater(tank_before)


func test_cost_rises_after_each_purchase() -> void:
	_own_taxi()
	var tires_before: float = Workshop.upgrade_cost("tires").to_float()
	Workshop.buy_upgrade("engine")
	var growth: float = Config.get_float("economy", "upgrade_cost_growth")
	var expected: float = roundf(tires_before * growth)
	assert_float(Workshop.upgrade_cost("tires").to_float()).is_equal_approx(expected, 0.01)


func test_tires_lower_the_wear_per_trip() -> void:
	_own_taxi()
	var before: float = Garage.current_spec().wear_per_trip
	Workshop.buy_upgrade("tires")
	assert_float(Garage.current_spec().wear_per_trip).is_less(before)


func test_upgrades_stop_at_max_level() -> void:
	_own_taxi()
	var max_level: int = Workshop.tree().find("tires").max_level
	for i: int in max_level:
		assert_bool(Workshop.buy_upgrade("tires")).is_true()
	assert_int(Workshop.check_upgrade("tires")).is_equal(UpgradeTree.Check.MAXED)
	assert_bool(Workshop.buy_upgrade("tires")).is_false()


func test_bad_saved_upgrades_are_dropped() -> void:
	Garage.restore("own", true, 0.0, 0.0, false, {"engine": 99})
	assert_dict(GameState.taxi_upgrades).is_empty()
	Garage.restore("own", true, 0.0, 0.0, false, {"engine": 2.0})
	assert_int(Workshop.upgrade_level("engine")).is_equal(2)
