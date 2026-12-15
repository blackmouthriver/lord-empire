extends GdUnitTestSuite
## Integración: mejoras de la empresa (HU-31) con Company, Fleet y el tablero de pedidos.


func before_test() -> void:
	Economy.start()
	Fleet.start()
	Company.start()
	# La sede en torre (HU-49) para que ninguna mejora espere por ella.
	GameState.hq_level = Headquarters.rules().level_count() - 1
	GameState.has_hired_before = false


func after_test() -> void:
	Garage.start()
	Company.start()
	Headquarters.start()
	Fleet.start()
	Economy.start()
	GameState.has_hired_before = false
	Weather.apply_to_board(GameState.order_board)


func _money(amount: float) -> void:
	GameState.add_money(BigNumber.from_float(amount))


func test_locked_until_the_first_driver_is_hired() -> void:
	_money(100000.0)
	assert_int(Company.check_upgrade("dispatch")).is_equal(UpgradeTree.Check.LOCKED)
	GameState.has_hired_before = true
	assert_int(Company.check_upgrade("dispatch")).is_equal(UpgradeTree.Check.OK)


func test_parent_upgrade_is_required() -> void:
	GameState.has_hired_before = true
	_money(100000.0)
	assert_int(Company.check_upgrade("training")).is_equal(UpgradeTree.Check.LOCKED)
	assert_bool(Company.buy_upgrade("dispatch")).is_true()
	assert_int(Company.check_upgrade("training")).is_equal(UpgradeTree.Check.OK)
	assert_int(Company.check_upgrade("payroll")).is_equal(UpgradeTree.Check.LOCKED)


func test_upgrades_change_dispatch_speed_and_salary() -> void:
	GameState.has_hired_before = true
	_money(100000.0)
	var salary: float = Fleet.salary_per_hour()
	var speed: float = Fleet.driver_settings()["seconds_per_unit"]
	Company.buy_upgrade("dispatch")
	Company.buy_upgrade("training")
	Company.buy_upgrade("payroll")
	assert_float(Company.dispatch_factor()).is_equal_approx(0.9, 0.0001)
	assert_float(Fleet.salary_per_hour()).is_equal_approx(salary * 0.9, 0.01)
	var faster: float = Fleet.driver_settings()["seconds_per_unit"]
	assert_float(faster).is_equal_approx(speed / 1.1, 0.0001)


func test_hired_drivers_get_the_upgrades() -> void:
	GameState.has_hired_before = true
	_money(100000.0)
	Garage.restore("own", true, 0.0, 0.0, false)
	assert_bool(Fleet.buy_car()).is_true()
	assert_bool(Fleet.hire_driver()).is_true()
	Company.buy_upgrade("dispatch")
	Company.buy_upgrade("training")
	if Fleet.driver_count() == 0:
		return
	var driver: FleetDriver = GameState.drivers[0]
	assert_float(driver.agent.seconds_per_unit).is_equal_approx(
		Fleet.driver_settings()["seconds_per_unit"], 0.0001
	)


func test_bad_saved_levels_are_ignored() -> void:
	Company.restore({"dispatch": 9})
	assert_dict(GameState.company_upgrades).is_empty()
	Company.restore({"dispatch": 1})
	assert_int(Company.upgrade_level("dispatch")).is_equal(1)
