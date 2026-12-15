extends GdUnitTestSuite
## Integración: vivienda (HU-21) con Housing, la renta por día, mudarse, comprar, mejoras y
## guardado.

const START: float = 90000.0
const RICH: float = 1.0e7

var _clock: FakeClock


func before_test() -> void:
	Orders.set_process(false)
	Driving.set_process(false)
	Simulation.set_process(false)
	_clock = FakeClock.new(START)
	Services.set_clock(_clock)
	_reset()


func after_test() -> void:
	Services.set_clock(SystemClock.new())
	_reset()
	Orders.set_process(true)
	Driving.set_process(true)
	Simulation.set_process(true)


func _reset() -> void:
	Orders.start(RandomNumberGenerator.new())
	Garage.start()
	Economy.start()
	Zones.start()
	Trips.start()
	Fleet.start()
	Housing.start()


func _homes() -> Array[HomeSpec]:
	return Housing.catalog().homes()


func _first_for_sale() -> HomeSpec:
	for home: HomeSpec in _homes():
		if home.is_for_sale():
			return home
	return null


func test_new_game_lives_rented_in_the_first_home() -> void:
	assert_str(GameState.home_id).is_equal(_homes()[0].id)
	assert_bool(Housing.is_owned(GameState.home_id)).is_false()
	assert_float(Housing.rent_per_day()).is_greater(0.0)


func test_rent_is_charged_per_game_day() -> void:
	GameState.money = BigNumber.from_float(1000.0)
	EventBus.sim_ticked.emit(Housing.day_seconds())
	var expected: float = 1000.0 - _homes()[0].rent_per_day
	assert_float(GameState.money.to_float()).is_equal_approx(expected, 0.01)


func test_unpaid_rent_becomes_debt_and_blocks_moving() -> void:
	GameState.money = BigNumber.from_float(0.0)
	EventBus.sim_ticked.emit(Housing.day_seconds())
	assert_float(GameState.home_rent_debt).is_greater(0.0)
	GameState.money = BigNumber.from_float(RICH)
	var check: HomeCatalog.MoveCheck = Housing.check_move(_homes()[1].id)
	assert_int(check).is_equal(HomeCatalog.MoveCheck.IN_DEBT)


func test_moving_pays_the_first_day() -> void:
	var target: HomeSpec = _homes()[1]
	GameState.money = BigNumber.from_float(target.rent_per_day + 10.0)
	assert_bool(Housing.move_to(target.id)).is_true()
	assert_str(GameState.home_id).is_equal(target.id)
	assert_float(GameState.money.to_float()).is_equal_approx(10.0, 0.01)


func test_buying_a_home_stops_the_rent() -> void:
	var target: HomeSpec = _first_for_sale()
	GameState.money = BigNumber.from_float(target.buy_cost + 500.0)
	assert_bool(Housing.buy(target.id)).is_true()
	assert_str(GameState.home_id).is_equal(target.id)
	assert_float(Housing.rent_per_day()).is_equal(0.0)
	EventBus.sim_ticked.emit(Housing.day_seconds())
	assert_float(GameState.money.to_float()).is_equal_approx(500.0, 0.01)
	assert_bool(Housing.buy(target.id)).is_false()


func test_moving_back_to_an_owned_home_is_free() -> void:
	var owned: HomeSpec = _first_for_sale()
	GameState.money = BigNumber.from_float(RICH)
	Housing.buy(owned.id)
	Housing.move_to(_homes()[0].id)
	var before: float = GameState.money.to_float()
	assert_bool(Housing.move_to(owned.id)).is_true()
	assert_float(GameState.money.to_float()).is_equal_approx(before, 0.01)


func test_bed_gives_more_experience_per_trip() -> void:
	GameState.money = BigNumber.from_float(RICH)
	assert_bool(Housing.buy_upgrade("bed")).is_true()
	assert_float(Housing.xp_bonus()).is_greater(0.0)
	var per_trip: float = Config.get_float("xp", "per_trip")
	Progress.restore(1, 0.0)
	Progress.call("_on_trip_completed", null, true)
	assert_float(GameState.xp).is_equal_approx(per_trip * (1.0 + Housing.xp_bonus()), 0.001)
	Progress.start()


func test_workshop_needs_the_bed_and_lowers_repairs() -> void:
	GameState.money = BigNumber.from_float(RICH)
	GameState.wear = 0.5
	var before: float = Garage.repair_cost().to_float()
	assert_bool(Housing.buy_upgrade("workshop")).is_false()
	Housing.buy_upgrade("bed")
	assert_bool(Housing.buy_upgrade("workshop")).is_true()
	assert_float(Garage.repair_cost().to_float()).is_less(before)


func test_restore_drops_unknown_homes() -> void:
	var owned: Array[String] = ["castle"]
	Housing.restore("castle", owned, 0.0, {})
	assert_str(GameState.home_id).is_equal(_homes()[0].id)
	assert_array(GameState.owned_homes).is_empty()
