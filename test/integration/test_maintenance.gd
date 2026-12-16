extends GdUnitTestSuite
## Integración (HU-53): las piezas de cada taxi de la flotilla se gastan, un taxi dañado no
## trabaja y se repara o se le cambian piezas desde la sede.


func before_test() -> void:
	Economy.start()
	Fleet.start()
	Company.start()
	Shops.start()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 53
	Maintenance.set_rng(rng)
	Garage.restore("own", true, 0.0, 0.0, false)
	GameState.add_money(BigNumber.from_float(1e6))
	assert_bool(Fleet.buy_car()).is_true()
	assert_bool(Fleet.hire_driver()).is_true()


func after_test() -> void:
	Garage.start()
	Fleet.start()
	Economy.start()
	GameState.has_hired_before = false


func test_trips_wear_the_parts_and_slow_the_cab() -> void:
	var driver: FleetDriver = GameState.drivers[0]
	var seconds_per_unit: float = driver.agent.seconds_per_unit
	for i: int in 5:
		driver.agent.delivered.emit(10.0)
		driver.broken = false
	assert_float(Maintenance.wears(0)["engine"]).is_greater(0.0)
	assert_float(driver.agent.seconds_per_unit).is_greater(seconds_per_unit)


func test_broken_cab_stops_until_repaired() -> void:
	var driver: FleetDriver = GameState.drivers[0]
	driver.broken = true
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 1
	Orders.start(rng)
	GameState.order_board.try_spawn(Services.clock.now_unix() + 60.0)
	driver.agent.decide_in = 0.0
	Fleet.advance(0.1)
	assert_object(driver.agent.job).is_null()
	var money: float = GameState.money.to_float()
	assert_bool(Maintenance.repair(0)).is_true()
	assert_float(GameState.money.to_float()).is_less(money)
	assert_bool(Maintenance.is_broken(0)).is_false()
	assert_bool(Maintenance.repair(0)).is_false()
	Orders.start(RandomNumberGenerator.new())


func test_replacing_a_part_leaves_it_new_and_saves() -> void:
	var driver: FleetDriver = GameState.drivers[0]
	driver.agent.delivered.emit(10.0)
	driver.broken = false
	assert_bool(Maintenance.replace_part(0, "nada")).is_false()
	assert_bool(Maintenance.replace_part(0, "tires")).is_true()
	assert_float(Maintenance.wears(0)["tires"]).is_equal(0.0)
	assert_bool(Maintenance.replace_part(0, "tires")).is_false()
	driver.broken = true
	Fleet.restore(GameState.fleet_cars, true, Fleet.records())
	assert_bool(Maintenance.is_broken(0)).is_true()
	assert_float(Maintenance.wears(0)["engine"]).is_greater(0.0)


func test_eventually_worn_cabs_break_down() -> void:
	var driver: FleetDriver = GameState.drivers[0]
	var broke: bool = false
	for i: int in 200:
		broke = Maintenance.after_trip(driver) or broke
	assert_bool(broke).is_true()


func test_offline_panel_counts_broken_cabs() -> void:
	assert_int(OfflinePanel.broken_taxis()).is_equal(0)
	GameState.drivers[0].broken = true
	assert_int(OfflinePanel.broken_taxis()).is_equal(1)
