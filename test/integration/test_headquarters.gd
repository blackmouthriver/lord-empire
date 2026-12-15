extends GdUnitTestSuite
## Integración (HU-49): la sede sale al contratar el primer conductor, sube de nivel con
## dinero, nivel y conductores, da más cupos de carros y abre mejoras de la empresa.


func before_test() -> void:
	Economy.start()
	Fleet.start()
	Company.start()
	Headquarters.start()
	Progress.start()
	Garage.restore("own", true, 0.0, 0.0, false)


func after_test() -> void:
	Garage.start()
	Company.start()
	Headquarters.start()
	Fleet.start()
	Progress.start()
	Economy.start()
	GameState.has_hired_before = false


func _hire(count: int) -> void:
	GameState.add_money(BigNumber.from_float(1e6))
	for i: int in count:
		assert_bool(Fleet.buy_car()).is_true()
		assert_bool(Fleet.hire_driver()).is_true()


func test_headquarters_opens_with_the_first_driver() -> void:
	assert_bool(Headquarters.is_open()).is_false()
	assert_bool(Headquarters.upgrade()).is_false()
	_hire(1)
	assert_bool(Headquarters.is_open()).is_true()
	assert_int(GameState.hq_level).is_equal(0)


func test_upgrade_needs_level_and_drivers_and_gives_more_slots() -> void:
	_hire(1)
	var rules: HeadquartersRules = Headquarters.rules()
	assert_int(Fleet.max_cars()).is_equal(rules.max_cars(0))
	assert_int(Headquarters.check_upgrade()).is_equal(HeadquartersRules.Check.NEEDS_LEVEL)
	Progress.restore(rules.next_min_level(0), 0.0)
	_hire(rules.next_min_drivers(0) - 1)
	var money: float = GameState.money.to_float()
	assert_bool(Headquarters.upgrade()).is_true()
	assert_int(GameState.hq_level).is_equal(1)
	assert_float(GameState.money.to_float()).is_equal_approx(money - rules.next_cost(0), 0.01)
	assert_int(Fleet.max_cars()).is_equal(rules.max_cars(1))


func test_company_upgrades_wait_for_the_office() -> void:
	_hire(1)
	GameState.add_money(BigNumber.from_float(1e6))
	assert_bool(Company.buy_upgrade("dispatch")).is_true()
	assert_int(Company.check_upgrade("training")).is_equal(UpgradeTree.Check.NEEDS_HQ)
	GameState.hq_level = 1
	assert_int(Company.check_upgrade("training")).is_equal(UpgradeTree.Check.OK)


func test_odd_saved_level_goes_back_to_garage() -> void:
	Headquarters.restore(99)
	assert_int(GameState.hq_level).is_equal(0)
	Headquarters.restore(2)
	assert_int(GameState.hq_level).is_equal(2)
