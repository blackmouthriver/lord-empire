extends GdUnitTestSuite
## HU-15: el bot juega con config/balance.json y la primera contratación debe caer dentro de
## [balance_targets.first_hire_minutes]. Si alguien cambia config/ y rompe la meta, el CI falla.
## Con 2 sesiones de 15 min al día, la meta de 25 a 40 minutos cae en el día 1 o 2.
## La corrida completa de 30 días con su resumen está en tools/simulate_balance.gd.

## Días que se simulan en las pruebas (la corrida de 30 días está en el CI).
const DAYS: int = 2


func _sim() -> BalanceSim:
	var sections: Dictionary = Config.load_json(Config.BALANCE_PATH)
	return BalanceSim.new(sections, World.city_graph, World.taxi_start_node, World.gas_stations)


func test_first_hire_is_within_target() -> void:
	var report: BalanceReport = _sim().run(DAYS)
	var target: Array[int] = Config.get_int_array("balance_targets", "first_hire_minutes")
	assert_int(report.first_hire_day).is_between(1, DAYS)
	(
		assert_bool(report.is_first_hire_within(target[0], target[1]))
		. override_failure_message(
			(
				"Primera contratación en el minuto %.1f; meta %d a %d"
				% [report.first_hire_minutes, target[0], target[1]]
			)
		)
		. is_true()
	)


func test_same_seed_gives_same_result() -> void:
	var first: BalanceReport = _sim().run(DAYS)
	var second: BalanceReport = _sim().run(DAYS)
	assert_float(second.first_hire_minutes).is_equal(first.first_hire_minutes)
	assert_array(second.money_by_day).is_equal(first.money_by_day)
	assert_int(second.player_trips).is_equal(first.player_trips)


func test_economy_is_not_broken_in_the_first_days() -> void:
	var report: BalanceReport = _sim().run(DAYS)
	assert_int(report.driver_quits).is_equal(0)
	assert_int(report.player_trips).is_greater(0)
	assert_int(report.driver_trips).is_greater(0)
	assert_float(report.money_by_day[0]).is_greater(0.0)
