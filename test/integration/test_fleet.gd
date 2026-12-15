extends GdUnitTestSuite
## Integración: comprar carros, contratar, trabajo de los conductores, salario, renuncia y
## despido con el gestor Fleet (HU-22).

const START: float = 30000.0

var _clock: FakeClock
var _hired: Array[bool] = []
var _left: Array[bool] = []
var _unpaid: int = 0


func before_test() -> void:
	Orders.set_process(false)
	Driving.set_process(false)
	Simulation.set_process(false)
	_clock = FakeClock.new(START)
	Services.set_clock(_clock)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 2024
	Orders.start(rng)
	Economy.start()
	Fleet.start()
	# Para comprar el segundo carro hace falta el taxi propio (HU-19).
	Garage.restore("own", true, 0.0, 0.0, false)
	_hired.clear()
	_left.clear()
	_unpaid = 0
	EventBus.driver_hired.connect(_on_hired)
	EventBus.driver_left.connect(_on_left)
	EventBus.driver_unpaid.connect(_on_unpaid)


func after_test() -> void:
	EventBus.driver_hired.disconnect(_on_hired)
	EventBus.driver_left.disconnect(_on_left)
	EventBus.driver_unpaid.disconnect(_on_unpaid)
	Services.set_clock(SystemClock.new())
	Orders.start(RandomNumberGenerator.new())
	Economy.start()
	Fleet.start()
	Garage.start()
	Orders.set_process(true)
	Driving.set_process(true)
	Simulation.set_process(true)


func _set_money(amount: float) -> void:
	GameState.money = BigNumber.from_float(amount)


func _hire_with(money: float) -> void:
	_set_money(Config.get_float("fleet", "second_car_cost") + money)
	assert_bool(Fleet.buy_car()).is_true()
	assert_bool(Fleet.hire_driver()).is_true()


func _spawn_orders(count: int) -> void:
	for i: int in count:
		_clock.advance(Config.get_float("orders", "spawn_interval_s"))
		GameState.order_board.try_spawn(_clock.now_unix())


func test_cannot_hire_without_a_free_car() -> void:
	assert_bool(Fleet.can_hire()).is_false()
	assert_bool(Fleet.hire_driver()).is_false()


func test_car_needs_money() -> void:
	_set_money(Config.get_float("fleet", "second_car_cost") - 1.0)
	assert_bool(Fleet.can_buy_car()).is_false()
	assert_bool(Fleet.buy_car()).is_false()
	_set_money(Config.get_float("fleet", "second_car_cost"))
	assert_bool(Fleet.buy_car()).is_true()
	assert_float(GameState.money.to_float()).is_equal(0.0)
	assert_bool(Fleet.can_hire()).is_true()
	assert_bool(Fleet.buy_car()).is_false()
	assert_int(GameState.fleet_cars).is_equal(1)


func test_first_hire_is_celebrated_only_once() -> void:
	_hire_with(100.0)
	Fleet.fire_driver(0)
	Fleet.hire_driver()
	assert_array(_hired).contains_exactly([true, false])


func test_salary_is_charged_per_game_hour() -> void:
	_hire_with(5000.0)
	# Sin pedidos en el tablero, solo cobra el salario.
	Fleet.advance(1800.0)
	var expected: float = 5000.0 - Fleet.salary_per_hour() / 2.0
	assert_float(GameState.money.to_float()).is_equal_approx(expected, 0.01)


func test_unpaid_driver_warns_once_and_quits_after_grace() -> void:
	_hire_with(0.0)
	var grace_s: float = Config.get_float("driver", "grace_hours") * Fleet.HOUR_S
	Fleet.advance(1.0)
	Fleet.advance(1.0)
	assert_int(_unpaid).is_equal(1)
	assert_bool(Fleet.is_driver_unpaid(0)).is_true()
	Fleet.advance(grace_s)
	assert_bool(Fleet.has_driver()).is_false()
	assert_array(_left).contains_exactly([false])


func test_fired_driver_stops_charging() -> void:
	_hire_with(1000.0)
	assert_bool(Fleet.fire_driver(0)).is_true()
	Fleet.advance(3600.0)
	assert_float(GameState.money.to_float()).is_equal_approx(1000.0, 0.001)
	assert_array(_left).contains_exactly([true])
	assert_bool(Fleet.fire_driver(0)).is_false()


func test_driver_takes_an_order_and_earns() -> void:
	_hire_with(1000.0)
	_spawn_orders(3)
	var before_orders: int = GameState.order_board.visible_orders().size()
	Fleet.advance(0.1)
	assert_bool(Fleet.is_driver_busy(0)).is_true()
	# Carrera (HU-47): el pedido sigue marcado hasta que el conductor recoge al pasajero.
	var job: DriverJob = GameState.drivers[0].agent.job
	assert_bool(GameState.order_board.is_claimed_by(job.order.id, Fleet.COMPANY)).is_true()
	var money_before: float = GameState.money.to_float()
	Fleet.advance(job.drive_s)
	assert_int(GameState.order_board.visible_orders().size()).is_less(before_orders)
	assert_float(GameState.money.to_float()).is_greater(money_before)
	assert_bool(Fleet.is_driver_busy(0)).is_false()
	Fleet.advance(job.rest_s + 0.1)
	assert_int(GameState.drivers[0].agent.node).is_equal(job.end_node())
	assert_object(GameState.drivers[0].agent.job).is_null()


func test_driver_position_moves_along_the_job() -> void:
	_hire_with(1000.0)
	_spawn_orders(2)
	var start: Vector2 = Fleet.driver_position(0)
	Fleet.advance(0.1)
	var job: DriverJob = GameState.drivers[0].agent.job
	Fleet.advance(job.drive_s / 2.0)
	assert_bool(Fleet.driver_position(0) != start or job.path.size() == 1).is_true()


func _on_hired(first_time: bool) -> void:
	_hired.append(first_time)


func _on_left(fired: bool) -> void:
	_left.append(fired)


func _on_unpaid() -> void:
	_unpaid += 1


func test_car_needs_own_taxi() -> void:
	Garage.start()
	_set_money(Config.get_float("fleet", "second_car_cost") * 10.0)
	assert_bool(Fleet.can_buy_car()).is_false()
	assert_bool(Fleet.buy_car()).is_false()


func test_each_car_costs_more_than_the_last() -> void:
	var first: float = Fleet.car_cost().to_float()
	_set_money(first)
	assert_bool(Fleet.buy_car()).is_true()
	var growth: float = Config.get_float("fleet", "car_cost_growth")
	assert_float(Fleet.car_cost().to_float()).is_equal_approx(roundf(first * growth), 0.5)


func test_cars_stop_at_the_maximum() -> void:
	_set_money(1.0e9)
	for i: int in Fleet.max_cars():
		assert_bool(Fleet.buy_car()).is_true()
	assert_bool(Fleet.can_buy_car()).is_false()
	assert_bool(Fleet.buy_car()).is_false()
	assert_int(GameState.fleet_cars).is_equal(Fleet.max_cars())


func test_one_driver_per_car() -> void:
	_set_money(1.0e9)
	Fleet.buy_car()
	Fleet.buy_car()
	assert_bool(Fleet.hire_driver()).is_true()
	assert_bool(Fleet.hire_driver()).is_true()
	assert_bool(Fleet.can_hire()).is_false()
	assert_bool(Fleet.hire_driver()).is_false()
	assert_int(Fleet.driver_count()).is_equal(2)
	assert_array(_hired).contains_exactly([true, false])


func test_each_driver_is_paid() -> void:
	_set_money(1.0e6)
	Fleet.buy_car()
	Fleet.buy_car()
	Fleet.hire_driver()
	Fleet.hire_driver()
	var before: float = GameState.money.to_float()
	Fleet.advance(1800.0)
	var expected: float = before - Fleet.salary_per_hour()
	assert_float(GameState.money.to_float()).is_equal_approx(expected, 0.01)


func test_firing_one_driver_keeps_the_others() -> void:
	_set_money(1.0e6)
	Fleet.buy_car()
	Fleet.buy_car()
	Fleet.hire_driver()
	Fleet.hire_driver()
	var second: FleetDriver = GameState.drivers[1]
	assert_bool(Fleet.fire_driver(0)).is_true()
	assert_int(Fleet.driver_count()).is_equal(1)
	assert_object(GameState.drivers[0]).is_same(second)
	assert_bool(Fleet.can_hire()).is_true()
	assert_bool(Fleet.fire_driver(5)).is_false()


func test_records_and_restore_keep_every_driver() -> void:
	_set_money(1.0e6)
	Fleet.buy_car()
	Fleet.buy_car()
	Fleet.buy_car()
	Fleet.hire_driver()
	Fleet.hire_driver()
	GameState.drivers[1].contract.debt = 7.5
	var saved: Array[DriverRecord] = Fleet.records()
	Fleet.start()
	Fleet.restore(3, true, saved)
	assert_int(GameState.fleet_cars).is_equal(3)
	assert_int(Fleet.driver_count()).is_equal(2)
	assert_float(GameState.drivers[1].contract.debt).is_equal(7.5)
	assert_bool(Fleet.can_hire()).is_true()
