extends Node
## Gestor de la flotilla: segundo carro, contratar y despedir al conductor, su trabajo y su
## salario. Avanza con los ticks de la simulación.
##
## Flujo: escena -> buy_second_car()/hire_driver()/fire_driver() -> core/fleet -> EventBus.
## El conductor toma pedidos del mismo tablero que el jugador con DriverBrain.

const HOUR_S: float = 3600.0

var _walker: RouteWalker = null
var _rest_position: Vector2 = Vector2.ZERO
## Mientras se calculan ganancias offline no se avisa de cada viaje del conductor.
var _quiet: bool = false


func _ready() -> void:
	EventBus.sim_ticked.connect(advance)
	start()


## Partida nueva: un solo carro y sin conductor.
func start() -> void:
	GameState.has_second_car = false
	GameState.has_hired_before = false
	_clear_driver()


## Precio del segundo carro.
func second_car_cost() -> BigNumber:
	return BigNumber.from_float(Config.get_float("fleet", "second_car_cost"))


## true si se puede comprar el segundo carro ahora: hace falta tener el taxi propio (HU-19).
func can_buy_second_car() -> bool:
	return (
		GameState.car_owned
		and not GameState.has_second_car
		and GameState.money.is_greater_or_equal(second_car_cost())
	)


## Comando: comprar el segundo carro. false si ya existe o no alcanza el dinero.
func buy_second_car() -> bool:
	if not can_buy_second_car() or not GameState.try_spend(second_car_cost()):
		return false
	GameState.has_second_car = true
	EventBus.second_car_bought.emit()
	return true


## true si hay conductor contratado.
func has_driver() -> bool:
	return GameState.driver_contract != null


## true si se puede contratar: hay segundo carro y nadie lo maneja.
func can_hire() -> bool:
	return GameState.has_second_car and not has_driver()


## Comando: contratar al conductor. Empieza en la salida del taxi.
func hire_driver() -> bool:
	if not can_hire():
		return false
	var grace_s: float = Config.get_float("driver", "grace_hours") * HOUR_S
	GameState.driver_contract = DriverContract.new(salary_per_hour(), grace_s)
	_start_agent(World.taxi_start_node)
	var first_time: bool = not GameState.has_hired_before
	GameState.has_hired_before = true
	EventBus.driver_hired.emit(first_time)
	return true


## Comando: despedir al conductor. Deja de trabajar y de cobrar.
func fire_driver() -> bool:
	if not has_driver():
		return false
	_clear_driver()
	EventBus.driver_left.emit(true)
	return true


## Salario por hora de juego.
func salary_per_hour() -> float:
	return Config.get_float("driver", "salary_per_hour")


## true si el conductor tiene salario sin pagar.
func is_driver_unpaid() -> bool:
	return has_driver() and GameState.driver_contract.is_behind()


## true si el conductor va manejando con un pasajero.
func is_driver_busy() -> bool:
	return GameState.driver_agent != null and GameState.driver_agent.is_busy()


## Posición del conductor en el mapa.
func driver_position() -> Vector2:
	var agent: DriverAgent = GameState.driver_agent
	if agent == null or agent.job == null or _walker == null:
		return _rest_position
	return _walker.position_at(agent.job.driven_seconds() / _seconds_per_unit())


## Ajustes del conductor para DriverAgent, desde config/balance.json.
func driver_settings() -> Dictionary:
	return {
		"decision_s": Config.get_float("driver", "decision_s"),
		"efficiency": Config.get_float("driver", "efficiency"),
		"seconds_per_unit": _seconds_per_unit(),
		"fuel_cost_per_block": _fuel_cost_per_block(),
		"late_ratio": Config.get_float("orders", "late_pay_ratio"),
	}


## Avanza seconds de juego: cobra el salario y mueve el trabajo del conductor. board es el
## tablero de pedidos que usa (por omisión el del juego).
func advance(seconds: float, board: OrderBoard = null) -> void:
	if not has_driver():
		return
	var payroll: PayrollResult = GameState.driver_contract.charge(
		GameState.money.to_float(), seconds
	)
	if payroll.paid > 0.0:
		GameState.try_spend(BigNumber.from_float(payroll.paid))
	if payroll.event == PayrollResult.Event.WARNED:
		EventBus.driver_unpaid.emit()
	elif payroll.event == PayrollResult.Event.QUIT:
		_clear_driver()
		EventBus.driver_left.emit(false)
		return
	var orders: OrderBoard = board if board != null else GameState.order_board
	GameState.driver_agent.advance(seconds, orders, World.city_graph)


## Trabajo del conductor mientras no se jugaba (HU-12): avanza seconds en pasos de step_s desde
## start_time, con su propio tablero de pedidos, sin avisar viaje por viaje. Usa las mismas
## reglas que el juego activo.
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
	if GameState.driver_agent != null:
		_walker = null
		_rest_position = _node_position(GameState.driver_agent.node)


## Carga la flotilla de una partida guardada (lo usa SaveGame). contract null = sin conductor.
func restore(
	has_second_car: bool, has_hired_before: bool, contract: DriverContract, driver_node: int
) -> void:
	GameState.has_second_car = has_second_car
	GameState.has_hired_before = has_hired_before
	_clear_driver()
	if contract != null and has_second_car:
		GameState.driver_contract = contract
		_start_agent(driver_node)


func _start_agent(node_id: int) -> void:
	var agent: DriverAgent = DriverAgent.new(node_id, driver_settings())
	agent.took_order.connect(_on_agent_took_order)
	agent.delivered.connect(_on_agent_delivered)
	GameState.driver_agent = agent
	_walker = null
	_rest_position = _node_position(node_id)


func _on_agent_took_order(order: Order, path: Array[int]) -> void:
	if _quiet:
		return
	_walker = _build_walker(path)
	EventBus.driver_took_order.emit(order)


func _on_agent_delivered(net: float) -> void:
	var amount: BigNumber = BigNumber.from_float(net)
	GameState.add_money(amount)
	if _quiet:
		return
	_rest_position = (
		_walker.position_at(_walker.total_cost()) if _walker != null else _rest_position
	)
	EventBus.driver_delivered.emit(amount, _rest_position)


func _clear_driver() -> void:
	GameState.driver_contract = null
	GameState.driver_agent = null
	_walker = null
	_rest_position = _node_position(World.taxi_start_node)


func _build_walker(path: Array[int]) -> RouteWalker:
	var points: PackedVector2Array = []
	var costs: Array[float] = []
	for i: int in path.size():
		points.append(_node_position(path[i]))
		if i > 0:
			costs.append(World.city_graph.edge_weight(path[i - 1], path[i]))
	return RouteWalker.new(points, costs)


func _fuel_cost_per_block() -> float:
	return Config.get_float("fuel", "per_unit") * Config.get_float("fuel", "price_per_liter")


func _seconds_per_unit() -> float:
	return Config.get_float("taxi", "seconds_per_unit")


func _node_position(node_id: int) -> Vector2:
	return World.city_layout.grid_to_world(World.city_graph.node_grid_position(node_id))
