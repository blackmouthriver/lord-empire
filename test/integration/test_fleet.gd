extends GdUnitTestSuite
## Integración: comprar el segundo carro, contratar, trabajo del conductor, salario, renuncia
## y despido con el gestor Fleet.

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
	assert_bool(Fleet.buy_second_car()).is_true()
	assert_bool(Fleet.hire_driver()).is_true()


func _spawn_orders(count: int) -> void:
	for i: int in count:
		_clock.advance(Config.get_float("orders", "spawn_interval_s"))
		GameState.order_board.try_spawn(_clock.now_unix())


func test_cannot_hire_without_second_car() -> void:
	assert_bool(Fleet.can_hire()).is_false()
	assert_bool(Fleet.hire_driver()).is_false()


func test_second_car_needs_money() -> void:
	_set_money(Config.get_float("fleet", "second_car_cost") - 1.0)
	assert_bool(Fleet.can_buy_second_car()).is_false()
	assert_bool(Fleet.buy_second_car()).is_false()
	_set_money(Config.get_float("fleet", "second_car_cost"))
	assert_bool(Fleet.buy_second_car()).is_true()
	assert_float(GameState.money.to_float()).is_equal(0.0)
	assert_bool(Fleet.can_hire()).is_true()
	assert_bool(Fleet.buy_second_car()).is_false()


func test_first_hire_is_celebrated_only_once() -> void:
	_hire_with(100.0)
	Fleet.fire_driver()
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
	assert_bool(Fleet.is_driver_unpaid()).is_true()
	Fleet.advance(grace_s)
	assert_bool(Fleet.has_driver()).is_false()
	assert_array(_left).contains_exactly([false])


func test_fired_driver_stops_charging() -> void:
	_hire_with(1000.0)
	assert_bool(Fleet.fire_driver()).is_true()
	Fleet.advance(3600.0)
	assert_float(GameState.money.to_float()).is_equal_approx(1000.0, 0.001)
	assert_array(_left).contains_exactly([true])
	assert_bool(Fleet.fire_driver()).is_false()


func test_driver_takes_an_order_and_earns() -> void:
	_hire_with(1000.0)
	_spawn_orders(3)
	var before_orders: int = GameState.order_board.visible_orders().size()
	Fleet.advance(0.1)
	assert_bool(Fleet.is_driver_busy()).is_true()
	assert_int(GameState.order_board.visible_orders().size()).is_equal(before_orders - 1)
	var job: DriverJob = GameState.driver_agent.job
	var money_before: float = GameState.money.to_float()
	Fleet.advance(job.drive_s)
	assert_float(GameState.money.to_float()).is_greater(money_before)
	assert_bool(Fleet.is_driver_busy()).is_false()
	Fleet.advance(job.rest_s + 0.1)
	assert_int(GameState.driver_agent.node).is_equal(job.end_node())
	assert_object(GameState.driver_agent.job).is_null()


func test_driver_position_moves_along_the_job() -> void:
	_hire_with(1000.0)
	_spawn_orders(2)
	var start: Vector2 = Fleet.driver_position()
	Fleet.advance(0.1)
	var job: DriverJob = GameState.driver_agent.job
	Fleet.advance(job.drive_s / 2.0)
	assert_bool(Fleet.driver_position() != start or job.path.size() == 1).is_true()


func _on_hired(first_time: bool) -> void:
	_hired.append(first_time)


func _on_left(fired: bool) -> void:
	_left.append(fired)


func _on_unpaid() -> void:
	_unpaid += 1


func test_second_car_needs_own_taxi() -> void:
	Garage.start()
	_set_money(Config.get_float("fleet", "second_car_cost") * 10.0)
	assert_bool(Fleet.can_buy_second_car()).is_false()
	assert_bool(Fleet.buy_second_car()).is_false()
