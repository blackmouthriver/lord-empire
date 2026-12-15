extends Node
## Gestor de la flotilla (HU-22): comprar carros, contratar y despedir conductores, su trabajo y
## su salario. Avanza con los ticks de la simulación.
##
## Flujo: escena -> buy_car()/hire_driver()/fire_driver() -> core/fleet -> EventBus.
## Cada conductor toma pedidos del mismo tablero que el jugador con DriverAgent.

const HOUR_S: float = 3600.0

## Mientras se calculan ganancias offline no se avisa de cada viaje.
var _quiet: bool = false
## Rutas ya calculadas, compartidas por todos los conductores.
var _routes: RouteCache = null


func _ready() -> void:
	EventBus.sim_ticked.connect(advance)
	# Con lluvia u hora pico cambian los pesos: las rutas guardadas ya no sirven.
	EventBus.weather_changed.connect(func(_rain: bool, _rush: bool) -> void: _routes.clear())
	start()


## Partida nueva: solo el taxi del jugador y sin conductores.
func start() -> void:
	GameState.fleet_cars = 0
	GameState.has_hired_before = false
	GameState.drivers.clear()
	_routes = RouteCache.new(World.city_graph)


## Carros de la flotilla que se pueden tener como máximo (sin contar el del jugador).
func max_cars() -> int:
	return int(Config.get_float("fleet", "max_cars"))


## Precio del próximo carro: sube con cada carro comprado.
func car_cost() -> BigNumber:
	return FleetRules.next_car_cost(
		GameState.fleet_cars,
		Config.get_float("fleet", "second_car_cost"),
		Config.get_float("fleet", "car_cost_growth")
	)


## true si se puede comprar otro carro ahora: hace falta el taxi propio (HU-19), no pasar del
## máximo y tener el dinero.
func can_buy_car() -> bool:
	return (
		GameState.car_owned
		and FleetRules.can_add_car(GameState.fleet_cars, max_cars())
		and GameState.money.is_greater_or_equal(car_cost())
	)


## Comando: comprar un carro para la flotilla.
func buy_car() -> bool:
	if not can_buy_car() or not GameState.try_spend(car_cost()):
		return false
	GameState.fleet_cars += 1
	EventBus.fleet_car_bought.emit(GameState.fleet_cars)
	return true


## Cuántos conductores hay contratados.
func driver_count() -> int:
	return GameState.drivers.size()


## true si hay al menos un conductor contratado.
func has_driver() -> bool:
	return not GameState.drivers.is_empty()


## true si se puede contratar: hay un carro sin conductor.
func can_hire() -> bool:
	return FleetRules.has_free_car(GameState.fleet_cars, driver_count())


## Comando: contratar un conductor. Empieza en la salida del taxi.
func hire_driver() -> bool:
	if not can_hire():
		return false
	_add_driver(_new_contract(), World.taxi_start_node)
	var first_time: bool = not GameState.has_hired_before
	GameState.has_hired_before = true
	EventBus.driver_hired.emit(first_time)
	return true


## Comando: despedir al conductor index. Deja de trabajar y de cobrar.
func fire_driver(index: int) -> bool:
	if index < 0 or index >= driver_count():
		return false
	GameState.drivers.remove_at(index)
	EventBus.driver_left.emit(true)
	return true


## Salario por hora de juego de cada conductor.
func salary_per_hour() -> float:
	return Config.get_float("driver", "salary_per_hour") * Company.salary_factor()


## true si el conductor index tiene salario sin pagar.
func is_driver_unpaid(index: int) -> bool:
	return _driver(index) != null and _driver(index).contract.is_behind()


## true si el conductor index va manejando con un pasajero.
func is_driver_busy(index: int) -> bool:
	return _driver(index) != null and _driver(index).agent.is_busy()


## Posición del conductor index en el mapa.
func driver_position(index: int) -> Vector2:
	var driver: FleetDriver = _driver(index)
	if driver == null:
		return _node_position(World.taxi_start_node)
	if driver.agent.job == null or driver.walker == null:
		return driver.rest_position
	return driver.walker.position_at(driver.agent.job.driven_seconds() / _seconds_per_unit())


## Ajustes del conductor para DriverAgent, desde config/balance.json.
func driver_settings() -> Dictionary:
	return {
		"decision_s": Config.get_float("driver", "decision_s"),
		"efficiency": Config.get_float("driver", "efficiency"),
		"seconds_per_unit": _seconds_per_unit(),
		"fuel_cost_per_block": _fuel_cost_per_block(),
		"late_ratio": Config.get_float("orders", "late_pay_ratio"),
	}


## Avanza seconds de juego: cobra los salarios y mueve el trabajo de cada conductor. board es
## el tablero de pedidos que usan (por omisión el del juego).
func advance(seconds: float, board: OrderBoard = null) -> void:
	var orders: OrderBoard = board if board != null else GameState.order_board
	for index: int in range(driver_count() - 1, -1, -1):
		var driver: FleetDriver = GameState.drivers[index]
		if not _pay(driver, seconds):
			GameState.drivers.remove_at(index)
			EventBus.driver_left.emit(false)
			continue
		driver.agent.advance(seconds, orders, World.city_graph)


## Trabajo de los conductores mientras no se jugaba (HU-12): avanza seconds en pasos de step_s
## desde start_time, con su propio tablero de pedidos, sin avisar viaje por viaje. Usa las
## mismas reglas que el juego activo.
func work_offline(start_time: float, seconds: float, step_s: float, board: OrderBoard) -> void:
	_quiet = true
	var elapsed: float = 0.0
	while elapsed < seconds and has_driver():
		var step: float = minf(step_s, seconds - elapsed)
		elapsed += step
		board.expire(start_time + elapsed)
		board.try_spawn(start_time + elapsed)
		advance(step, board)
	_quiet = false
	for driver: FleetDriver in GameState.drivers:
		driver.walker = null
		driver.rest_position = _node_position(driver.agent.node)


## Lleva las mejoras de la empresa (HU-31) a los conductores que ya trabajan: velocidad y
## salario.
func apply_company() -> void:
	for driver: FleetDriver in GameState.drivers:
		driver.agent.seconds_per_unit = _seconds_per_unit()
		driver.contract.salary_per_hour = salary_per_hour()


## Conductores para guardar (lo usa SaveGame).
func records() -> Array[DriverRecord]:
	var result: Array[DriverRecord] = []
	for driver: FleetDriver in GameState.drivers:
		var contract: DriverContract = driver.contract
		result.append(
			DriverRecord.new(driver.agent.node, contract.debt, contract.unpaid_s, contract.warned)
		)
	return result


## Carga la flotilla de una partida guardada (lo usa SaveGame).
func restore(cars: int, hired_before: bool, saved: Array[DriverRecord]) -> void:
	start()
	GameState.fleet_cars = cars
	GameState.has_hired_before = hired_before
	for record: DriverRecord in saved:
		if not can_hire():
			break
		var contract: DriverContract = _new_contract()
		contract.debt = record.debt
		contract.unpaid_s = record.unpaid_s
		contract.warned = record.warned
		_add_driver(contract, record.node)


## Paga el salario de seconds. false si el conductor renunció por no cobrar.
func _pay(driver: FleetDriver, seconds: float) -> bool:
	var payroll: PayrollResult = driver.contract.charge(GameState.money.to_float(), seconds)
	if payroll.paid > 0.0:
		GameState.try_spend(BigNumber.from_float(payroll.paid))
	if payroll.event == PayrollResult.Event.WARNED:
		EventBus.driver_unpaid.emit()
	return payroll.event != PayrollResult.Event.QUIT


func _new_contract() -> DriverContract:
	var grace_s: float = Config.get_float("driver", "grace_hours") * HOUR_S
	return DriverContract.new(salary_per_hour(), grace_s)


func _add_driver(contract: DriverContract, node_id: int) -> void:
	var agent: DriverAgent = DriverAgent.new(node_id, driver_settings())
	agent.router = _routes.find
	# Los pasajeros recurrentes (HU-28) solo viajan con el jugador.
	agent.order_filter = func(order: Order) -> bool: return not order.is_special()
	var driver: FleetDriver = FleetDriver.new(contract, agent)
	driver.rest_position = _node_position(node_id)
	agent.took_order.connect(_on_agent_took_order.bind(driver))
	agent.delivered.connect(_on_agent_delivered.bind(driver))
	GameState.drivers.append(driver)


func _driver(index: int) -> FleetDriver:
	if index < 0 or index >= driver_count():
		return null
	return GameState.drivers[index]


func _on_agent_took_order(order: Order, path: Array[int], driver: FleetDriver) -> void:
	if _quiet:
		return
	driver.walker = _build_walker(path)
	EventBus.driver_took_order.emit(order)


func _on_agent_delivered(net: float, driver: FleetDriver) -> void:
	var amount: BigNumber = BigNumber.from_float(net)
	GameState.add_money(amount)
	if _quiet:
		return
	if driver.walker != null:
		driver.rest_position = driver.walker.position_at(driver.walker.total_cost())
	EventBus.driver_delivered.emit(amount, driver.rest_position)


func _build_walker(path: Array[int]) -> RouteWalker:
	return MapPaths.build_walker(World.city_graph, World.city_layout, path)


func _fuel_cost_per_block() -> float:
	return Config.get_float("fuel", "per_unit") * Config.get_float("fuel", "price_per_liter")


func _seconds_per_unit() -> float:
	return Config.get_float("taxi", "seconds_per_unit") / (1.0 + Company.driver_speed_bonus())


func _node_position(node_id: int) -> Vector2:
	return MapPaths.node_position(World.city_graph, World.city_layout, node_id)
