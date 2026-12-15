extends GdUnitTestSuite
## Integración: el gestor Simulation corre ticks fijos y aplica la economía pasiva a GameState.


func before_test() -> void:
	Simulation.set_process(false)
	GameState.money = BigNumber.from_float(100.0)
	# Sin renta de vivienda (HU-21): la prueba mide solo su propio dinero.
	var first: String = Housing.catalog().first().id
	var owned: Array[String] = [first]
	Housing.restore(first, owned, 0.0, {})


func after_test() -> void:
	Housing.start()
	Simulation.remove_source("test_driver")
	Simulation.remove_source("test_rent")
	Simulation.set_process(true)


func test_ten_ticks_add_one_second_of_income() -> void:
	Simulation.add_source(IncomeSource.new("test_driver", 5.0, 1.0))
	var before_ticks: int = Simulation.ticks_run()
	Simulation.run_ticks(int(Config.get_float("sim", "ticks_per_second")))
	assert_int(Simulation.ticks_run() - before_ticks).is_equal(10)
	assert_float(GameState.money.to_float()).is_equal_approx(104.0, 0.001)


func test_costs_never_make_money_negative() -> void:
	Simulation.add_source(IncomeSource.new("test_rent", 0.0, 500.0))
	Simulation.run_ticks(10)
	assert_bool(GameState.money.is_zero()).is_true()


func test_money_change_is_announced() -> void:
	var totals: Array[BigNumber] = []
	var listener: Callable = func(total: BigNumber) -> void: totals.append(total)
	EventBus.money_changed.connect(listener)
	Simulation.add_source(IncomeSource.new("test_driver", 10.0, 0.0))
	Simulation.run_ticks(1)
	EventBus.money_changed.disconnect(listener)
	assert_int(totals.size()).is_equal(1)


func test_without_sources_money_stays_the_same() -> void:
	Simulation.run_ticks(10)
	assert_float(GameState.money.to_float()).is_equal(100.0)
