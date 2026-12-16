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
	Shops.start()
	Offline.set_rng(_seeded())


func _seeded() -> RandomNumberGenerator:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = SEED
	return rng


func _hire_with_money(money: float) -> void:
	GameState.money = BigNumber.from_float(money)
	var saved: Array[DriverRecord] = [DriverRecord.new(World.taxi_start_node)]
	Fleet.restore(1, true, saved)


func _on_earned(net: float, seconds: float, shops: float) -> void:
	_earned.append([net, seconds, shops])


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


## Se comparan 3 horas: en 1 hora el azar de los pedidos solo ya movía la diferencia cerca
## del 5 % (con los efectos de la vivienda, HU-57, llegó a 5,7 %; en 3 horas queda en 0,5 %).
func test_offline_matches_active_play_within_five_percent() -> void:
	var tick_s: float = 1.0 / Config.get_float("sim", "ticks_per_second")
	# Las noticias de la ciudad (HU-60) son al azar y no existen offline: se apagan para comparar.
	var news: Dictionary = Config.get_section("city_news")
	var chance: float = news["chance_per_hour"]
	news["chance_per_hour"] = 0.0
	CityNews.start()
	_hire_with_money(RICH)
	var active: float = Offline.simulate(START, 3.0 * HOUR_S, tick_s)
	_reset()
	_hire_with_money(RICH)
	var offline: float = Offline.simulate(
		START, 3.0 * HOUR_S, Config.get_float("economy", "offline_step_s")
	)
	news["chance_per_hour"] = chance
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


func test_managed_shops_earn_offline_apart() -> void:
	GameState.money = BigNumber.from_float(RICH)
	Progress.restore(Config.get_int_array("career", "stage_levels")[1], 0.0)
	assert_bool(Shops.buy("fruit")).is_true()
	assert_bool(Shops.buy("flowers")).is_true()
	# Sin gerente no se paga nada (y no hay conductores).
	assert_float(Offline.catch_up(START, START + HOUR_S)).is_equal(0.0)
	assert_bool(ShopStaff.hire_manager("fruit", "chela")).is_true()
	assert_bool(ShopStaff.can_hire("flowers", "chela")).is_false()
	var before: float = GameState.money.to_float()
	var paid: float = Offline.catch_up(START, START + HOUR_S)
	var manager: ManagerSpec = Shops.catalog.find_manager("chela")
	# Ganancia del negocio (HU-50: ingreso menos costos, sin el gerente) × habilidad menos salario.
	# Offline cuenta la demanda promedio del día y el arriendo (HU-80).
	var books: ShopLedger = ShopStaff.ledger("fruit", HOUR_S, false)
	var expected: float = manager.offline_net(books.net() + books.manager, HOUR_S)
	assert_float(paid).is_equal_approx(expected, 0.01)
	assert_float(GameState.money.to_float() - before).is_equal_approx(expected, 0.01)
	assert_float(_earned[0][2] as float).is_equal_approx(expected, 0.01)
	# Jugar activo rinde más que con gerente.
	assert_float(expected).is_less(Shops.income_per_minute("fruit") * 60.0)
	assert_bool(ShopStaff.fire_manager("fruit")).is_true()
	assert_bool(ShopStaff.fire_manager("fruit")).is_false()
