extends GdUnitTestSuite
## Pruebas de DriverAgent: decide cada cierto tiempo, toma, entrega, descansa y filtra.


func _graph() -> CityGraph:
	var nodes: Array = []
	var edges: Array = []
	for i: int in 6:
		nodes.append({"id": i, "x": i, "y": 0})
	for i: int in 5:
		edges.append({"from": i, "to": i + 1, "weight": 1.0})
	return CityGraph.from_dict({"nodes": nodes, "edges": edges})


## Tablero con un pedido de 1 a 3 que paga $40.
func _board() -> OrderBoard:
	var rules: OrderRules = (
		OrderRules
		. from_dict(
			{
				"base_pay": 20.0,
				"pay_per_unit": 10.0,
				"spawn_interval_s": 1.0,
				"max_visible": 1,
				"expire_s": 1000.0,
				"time_limit_base_s": 100.0,
				"time_limit_per_unit_s": 0.0,
			}
		)
	)
	var generator: FixedGenerator = FixedGenerator.new(_graph(), rules)
	var board: OrderBoard = OrderBoard.new(generator, rules, 0.0)
	board.try_spawn(1.0)
	return board


func _agent() -> DriverAgent:
	return (
		DriverAgent
		. new(
			0,
			{
				"decision_s": 5.0,
				"efficiency": 0.5,
				"seconds_per_unit": 1.0,
				"fuel_cost_per_block": 1.0,
				"late_ratio": 0.5,
			}
		)
	)


func test_takes_order_and_delivers_net_of_fuel() -> void:
	var agent: DriverAgent = _agent()
	var board: OrderBoard = _board()
	assert_float(agent.advance(0.1, board, _graph())).is_equal(0.0)
	assert_bool(agent.is_busy()).is_true()
	assert_int(board.visible_count()).is_equal(0)
	# 3 cuadras (0 -> 1 -> 3) a 1 s cada una; paga 40 - 3 de gasolina.
	assert_float(agent.advance(3.0, board, _graph())).is_equal(37.0)
	assert_bool(agent.is_busy()).is_false()
	assert_int(agent.deliveries).is_equal(1)


func test_rests_then_waits_decision_time() -> void:
	var agent: DriverAgent = _agent()
	var board: OrderBoard = _board()
	agent.advance(0.1, board, _graph())
	# Con 50 % de rendimiento descansa lo mismo que manejó más la decisión: 3 + 5 = 8 s.
	agent.advance(3.0 + 7.9, board, _graph())
	assert_object(agent.job).is_not_null()
	agent.advance(0.2, board, _graph())
	assert_object(agent.job).is_null()
	assert_int(agent.node).is_equal(3)
	assert_float(agent.decide_in).is_equal(5.0)


func test_filter_can_reject() -> void:
	var agent: DriverAgent = _agent()
	agent.accept_filter = func(_pick: DriverPick) -> bool: return false
	var board: OrderBoard = _board()
	assert_bool(agent.try_take(board, _graph())).is_false()
	assert_int(board.visible_count()).is_equal(1)


func test_order_filter_hides_orders_before_choosing() -> void:
	var agent: DriverAgent = _agent()
	agent.order_filter = func(_order: Order) -> bool: return false
	var board: OrderBoard = _board()
	assert_bool(agent.try_take(board, _graph())).is_false()
	assert_int(board.visible_count()).is_equal(1)
	agent.order_filter = func(order: Order) -> bool: return order.distance >= 2
	assert_bool(agent.try_take(board, _graph())).is_true()


func test_player_pays_fuel_apart() -> void:
	var agent: DriverAgent = _agent()
	agent.charge_fuel_per_trip = false
	var board: OrderBoard = _board()
	agent.advance(0.1, board, _graph())
	assert_float(agent.advance(3.0, board, _graph())).is_equal(40.0)


func test_place_resets_job() -> void:
	var agent: DriverAgent = _agent()
	agent.advance(0.1, _board(), _graph())
	agent.place(5)
	assert_int(agent.node).is_equal(5)
	assert_object(agent.job).is_null()
	assert_bool(agent.try_take(null, _graph())).is_false()


## Generador de pedidos siempre igual: de 1 a 3.
class FixedGenerator:
	extends OrderGenerator

	var _fixed_rules: OrderRules

	func _init(graph: CityGraph, rules: OrderRules) -> void:
		super(graph, rules, RandomNumberGenerator.new())
		_fixed_rules = rules

	func generate(order_id: int, now: float) -> Order:
		var order: Order = Order.new(order_id, 1, 3, 2)
		order.pay = _fixed_rules.pay_for(2)
		order.time_limit_s = _fixed_rules.time_limit_for(2)
		order.created_at = now
		order.expires_at = now + _fixed_rules.expire_s
		return order


func test_dispatched_agent_waits_for_the_central() -> void:
	var agent: DriverAgent = _agent()
	agent.dispatched = true
	var board: OrderBoard = _board()
	agent.advance(10.0, board, _graph())
	assert_object(agent.job).is_null()
	var order: Order = board.visible_orders()[0]
	var pick: DriverPick = DriverBrain.evaluate(order, agent.node, _graph(), 1.0)
	assert_bool(agent.take(pick, board)).is_true()
	assert_bool(agent.is_busy()).is_true()
	# Ya no está en el tablero ni puede tomar otro mientras trabaja.
	assert_bool(agent.take(pick, board)).is_false()
	assert_bool(agent.take(null, board)).is_false()


func test_race_mode_claims_and_first_to_arrive_picks_up() -> void:
	var board: OrderBoard = _board()
	var order: Order = board.visible_orders()[0]
	var winner: DriverAgent = _agent()
	winner.race_mode = true
	winner.company = "player"
	var loser: DriverAgent = _agent()
	loser.race_mode = true
	loser.company = "rival"
	loser.place(0)
	winner.place(1)
	assert_bool(winner.try_take(board, _graph())).is_true()
	assert_bool(loser.try_take(board, _graph())).is_true()
	# Los dos van por el mismo pedido: sigue en el tablero, en disputa.
	assert_int(board.visible_count()).is_equal(1)
	assert_bool(board.is_contested(order.id)).is_true()
	# Ninguno del mismo equipo lo vuelve a pedir.
	var mate: DriverAgent = _agent()
	mate.race_mode = true
	mate.company = "player"
	assert_bool(mate.try_take(board, _graph())).is_false()
	var picked: Array[bool] = []
	winner.picked_up.connect(func(_o: Order, contested: bool) -> void: picked.append(contested))
	var lost: Array[Order] = []
	loser.lost_race.connect(func(o: Order) -> void: lost.append(o))
	winner.advance(0.5, board, _graph())
	assert_array(picked).contains_exactly([true])
	assert_int(board.visible_count()).is_equal(0)
	loser.advance(1.5, board, _graph())
	assert_int(lost.size()).is_equal(1)
	assert_object(loser.job).is_null()
	assert_int(loser.node).is_equal(order.origin)
