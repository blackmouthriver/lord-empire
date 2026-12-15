extends GdUnitTestSuite
## Integración: la central de despacho (HU-36) se compra desde la etapa 4 y reparte los pedidos
## a los conductores libres sin esperar a que decidan solos.


func before_test() -> void:
	Economy.start()
	Fleet.start()
	Company.start()
	# La sede en torre (HU-49) para que ninguna mejora espere por ella.
	GameState.hq_level = Headquarters.rules().level_count() - 1
	Progress.start()
	GameState.has_hired_before = true
	GameState.add_money(BigNumber.from_float(100000.0))
	for track_id: String in ["dispatch", "training", "payroll"]:
		Company.buy_upgrade(track_id)


func after_test() -> void:
	Garage.start()
	Company.start()
	Headquarters.start()
	Fleet.start()
	Progress.start()
	Economy.start()
	Orders.start(RandomNumberGenerator.new())
	GameState.has_hired_before = false


func _stage_four_level() -> int:
	return Config.get_int_array("career", "stage_levels")[3]


func test_central_needs_stage_four() -> void:
	assert_int(Company.check_upgrade("central")).is_equal(UpgradeTree.Check.NEEDS_LEVEL)
	Progress.restore(_stage_four_level(), 0.0)
	assert_int(Company.check_upgrade("central")).is_equal(UpgradeTree.Check.OK)
	assert_bool(Company.has_central()).is_false()
	assert_bool(Company.buy_upgrade("central")).is_true()
	assert_bool(Company.has_central()).is_true()


func test_central_assigns_orders_and_drivers_work_better() -> void:
	Garage.restore("own", true, 0.0, 0.0, false)
	assert_bool(Fleet.buy_car()).is_true()
	assert_bool(Fleet.hire_driver()).is_true()
	var base: float = Fleet.driver_settings()["efficiency"]
	Progress.restore(_stage_four_level(), 0.0)
	Company.buy_upgrade("central")
	var agent: DriverAgent = GameState.drivers[0].agent
	assert_bool(agent.dispatched).is_true()
	assert_float(agent.efficiency).is_greater(base)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 36
	Orders.start(rng)
	var board: OrderBoard = GameState.order_board
	var now: float = Services.clock.now_unix()
	for i: int in 5:
		board.try_spawn(now + 60.0 * i)
	agent.decide_in = 999.0
	Fleet.advance(0.1)
	assert_object(agent.job).is_not_null()
