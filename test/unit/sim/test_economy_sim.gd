extends GdUnitTestSuite
## Pruebas de EconomySim: ingresos y gastos por segundo, dinero que no baja de 0 y
## simulación en pasos grandes contra paso a paso (diferencia menor a 5 %).

const SMALL_STEP_S: float = 0.1
const BIG_STEP_S: float = 60.0
const HOUR_S: float = 3600.0
const MAX_ERROR: float = 0.05


func _sim(sources: Array[IncomeSource]) -> EconomySim:
	var sim: EconomySim = EconomySim.new()
	for source: IncomeSource in sources:
		sim.add_source(source)
	return sim


func test_without_sources_money_does_not_change() -> void:
	var money: BigNumber = _sim([]).step(BigNumber.from_float(50.0), 1.0)
	assert_float(money.to_float()).is_equal(50.0)


func test_net_rate_adds_income_and_subtracts_costs() -> void:
	var sim: EconomySim = _sim(
		[IncomeSource.new("driver", 3.0, 1.0), IncomeSource.new("rent", 0.0, 0.5)]
	)
	assert_float(sim.net_per_second()).is_equal(1.5)
	assert_float(sim.step(BigNumber.from_float(10.0), 2.0).to_float()).is_equal_approx(13.0, 0.0001)


func test_money_never_goes_below_zero() -> void:
	var sim: EconomySim = _sim([IncomeSource.new("rent", 0.0, 5.0)])
	assert_bool(sim.step(BigNumber.from_float(3.0), 1.0).is_zero()).is_true()


func test_remove_source() -> void:
	var sim: EconomySim = _sim([IncomeSource.new("driver", 3.0, 1.0)])
	sim.remove_source("driver")
	assert_float(sim.net_per_second()).is_equal(0.0)


func test_big_steps_match_small_steps_with_income() -> void:
	var sim: EconomySim = _sim(
		[IncomeSource.new("driver", 2.4, 0.67), IncomeSource.new("bakery", 2.0, 0.0)]
	)
	_assert_close(sim, BigNumber.from_float(50.0), 2.0 * HOUR_S)


func test_big_steps_match_small_steps_when_money_runs_out() -> void:
	var sim: EconomySim = _sim([IncomeSource.new("driver", 2.0, 3.0)])
	_assert_close(sim, BigNumber.from_float(1000.0), HOUR_S)


func _assert_close(sim: EconomySim, start: BigNumber, seconds: float) -> void:
	var precise: float = sim.simulate(start, seconds, SMALL_STEP_S).to_float()
	var fast: float = sim.simulate(start, seconds, BIG_STEP_S).to_float()
	var scale: float = maxf(absf(precise), 1.0)
	assert_float(absf(fast - precise) / scale).is_less(MAX_ERROR)
