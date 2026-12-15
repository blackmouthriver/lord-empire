extends Node
## Gestor de la flotilla: segundo carro, contratar y despedir al conductor, su trabajo y su
## salario. Avanza con los ticks de la simulación.
##
## Flujo: escena -> buy_second_car()/hire_driver()/fire_driver() -> core/fleet -> EventBus.
## El conductor toma pedidos del mismo tablero que el jugador con DriverBrain.

const HOUR_S: float = 3600.0

var _decide_in: float = 0.0
var _walker: RouteWalker = null
var _rest_position: Vector2 = Vector2.ZERO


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


## true si se puede comprar el segundo carro ahora.
func can_buy_second_car() -> bool:
	return not GameState.has_second_car and GameState.money.is_greater_or_equal(second_car_cost())


## Comando: comprar el segundo carro. false si ya existe o no alcanza el dinero.
func buy_second_car() -> bool:
	if GameState.has_second_car or not GameState.try_spend(second_car_cost()):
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
	_place_driver(World.taxi_start_node)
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
	return GameState.driver_job != null and GameState.driver_job.is_driving()


## Posición del conductor en el mapa.
func driver_position() -> Vector2:
	var job: DriverJob = GameState.driver_job
	if job == null or _walker == null:
		return _rest_position
	return _walker.position_at(job.driven_seconds() / _seconds_per_unit())


## Avanza seconds de juego: cobra el salario y mueve el trabajo del conductor.
func advance(seconds: float) -> void:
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
	_advance_job(seconds)


## Carga la flotilla de una partida guardada (lo usa SaveGame). contract null = sin conductor.
func restore(
	has_second_car: bool, has_hired_before: bool, contract: DriverContract, driver_node: int
) -> void:
	GameState.has_second_car = has_second_car
	GameState.has_hired_before = has_hired_before
	_clear_driver()
	if contract != null and has_second_car:
		GameState.driver_contract = contract
		_place_driver(driver_node)


func _advance_job(seconds: float) -> void:
	var job: DriverJob = GameState.driver_job
	if job == null:
		_decide_in -= seconds
		if _decide_in <= 0.0:
			_decide_in = Config.get_float("driver", "decision_s")
			_try_take_order()
		return
	if job.advance(seconds):
		_deliver(job)
	if job.is_finished():
		_place_driver(job.end_node())
		_decide_in = Config.get_float("driver", "decision_s")


func _try_take_order() -> void:
	if GameState.order_board == null:
		return
	var pick: DriverPick = DriverBrain.choose(
		GameState.order_board.visible_orders(),
		GameState.driver_node,
		World.city_graph,
		_fuel_cost_per_block()
	)
	if pick == null:
		return
	GameState.order_board.remove(pick.order.id)
	var drive_s: float = pick.total_cost() * _seconds_per_unit()
	var rest_s: float = DriverJob.rest_for(
		drive_s + Config.get_float("driver", "decision_s"), Config.get_float("driver", "efficiency")
	)
	GameState.driver_job = DriverJob.new(pick.order, pick.path(), drive_s, rest_s)
	_walker = _build_walker(pick.path())
	EventBus.driver_took_order.emit(pick.order)


## Entrega: cobra el pago (la mitad si llegó tarde) menos la gasolina del recorrido.
func _deliver(job: DriverJob) -> void:
	var late_ratio: float = Config.get_float("orders", "late_pay_ratio")
	var pay: BigNumber = Fare.payout(job.order.pay, not job.is_late(), late_ratio)
	var fuel: BigNumber = BigNumber.from_float(_fuel_cost_per_block() * (job.path.size() - 1))
	var net: BigNumber = pay.subtract(fuel)
	if net.is_negative():
		net = BigNumber.zero()
	GameState.add_money(net)
	_rest_position = _node_position(job.end_node())
	EventBus.driver_delivered.emit(net, _rest_position)


func _place_driver(node_id: int) -> void:
	GameState.driver_node = node_id
	GameState.driver_job = null
	_walker = null
	_rest_position = _node_position(node_id)


func _clear_driver() -> void:
	GameState.driver_contract = null
	_place_driver(World.taxi_start_node)
	_decide_in = 0.0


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
