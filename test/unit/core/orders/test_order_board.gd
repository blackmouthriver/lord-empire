extends GdUnitTestSuite
## Pruebas de OrderBoard: aparición cada intervalo, tope de pedidos visibles y vencimiento.

const START: float = 1000.0


func _rules() -> OrderRules:
	return (
		OrderRules
		. from_dict(
			{
				"base_pay": 20,
				"pay_per_unit": 8,
				"spawn_interval_s": 8,
				"max_visible": 4,
				"expire_s": 30,
				"time_limit_base_s": 10,
				"time_limit_per_unit_s": 2.5,
			}
		)
	)


func _board(clock: FakeClock) -> OrderBoard:
	var nodes: Array[Dictionary] = []
	var edges: Array[Dictionary] = []
	for i: int in 6:
		nodes.append({"id": i, "x": i, "y": 0})
		if i > 0:
			edges.append({"from": i - 1, "to": i, "weight": 1.0, "one_way": false})
	var graph: CityGraph = CityGraph.from_dict({"nodes": nodes, "edges": edges})
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 5
	return OrderBoard.new(OrderGenerator.new(graph, _rules(), rng), _rules(), clock.now_unix())


func test_no_order_before_the_interval() -> void:
	var clock: FakeClock = FakeClock.new(START)
	var board: OrderBoard = _board(clock)
	clock.advance(7.9)
	assert_object(board.try_spawn(clock.now_unix())).is_null()
	assert_int(board.visible_count()).is_equal(0)


func test_order_appears_after_the_interval() -> void:
	var clock: FakeClock = FakeClock.new(START)
	var board: OrderBoard = _board(clock)
	clock.advance(8.0)
	var order: Order = board.try_spawn(clock.now_unix())
	assert_object(order).is_not_null()
	assert_int(board.visible_count()).is_equal(1)
	assert_object(board.find(order.id)).is_same(order)
	# Hasta el siguiente intervalo no aparece otro.
	assert_object(board.try_spawn(clock.now_unix())).is_null()


func test_orders_have_unique_ids() -> void:
	var clock: FakeClock = FakeClock.new(START)
	var board: OrderBoard = _board(clock)
	clock.advance(8.0)
	var first: Order = board.try_spawn(clock.now_unix())
	clock.advance(8.0)
	var second: Order = board.try_spawn(clock.now_unix())
	assert_int(first.id).is_not_equal(second.id)


func test_no_more_than_max_visible_orders() -> void:
	var clock: FakeClock = FakeClock.new(START)
	var board: OrderBoard = _board(clock)
	for i: int in 4:
		clock.advance(8.0)
		assert_object(board.try_spawn(clock.now_unix())).is_not_null()
	clock.advance(8.0)
	assert_object(board.try_spawn(clock.now_unix())).is_null()
	assert_int(board.visible_count()).is_equal(4)


func test_unaccepted_order_expires() -> void:
	var clock: FakeClock = FakeClock.new(START)
	var board: OrderBoard = _board(clock)
	clock.advance(8.0)
	var order: Order = board.try_spawn(clock.now_unix())
	clock.advance(29.9)
	assert_array(board.expire(clock.now_unix())).is_empty()
	clock.advance(0.1)
	var expired: Array[Order] = board.expire(clock.now_unix())
	assert_int(expired.size()).is_equal(1)
	assert_int(expired[0].id).is_equal(order.id)
	assert_int(board.visible_count()).is_equal(0)
	assert_object(board.find(order.id)).is_null()


func test_expiring_frees_room_for_new_orders() -> void:
	var clock: FakeClock = FakeClock.new(START)
	var board: OrderBoard = _board(clock)
	for i: int in 4:
		clock.advance(8.0)
		board.try_spawn(clock.now_unix())
	clock.advance(8.0)
	board.expire(clock.now_unix())
	assert_int(board.visible_count()).is_equal(3)
	assert_object(board.try_spawn(clock.now_unix())).is_not_null()


func test_remove_takes_order_off_the_board() -> void:
	var clock: FakeClock = FakeClock.new(START)
	var board: OrderBoard = _board(clock)
	clock.advance(8.0)
	var order: Order = board.try_spawn(clock.now_unix())
	assert_bool(board.remove(order.id)).is_true()
	assert_bool(board.remove(order.id)).is_false()
	assert_array(board.visible_orders()).is_empty()


func test_remaining_ratio_counts_down() -> void:
	var clock: FakeClock = FakeClock.new(START)
	var board: OrderBoard = _board(clock)
	clock.advance(8.0)
	var order: Order = board.try_spawn(clock.now_unix())
	assert_float(order.remaining_ratio(clock.now_unix())).is_equal(1.0)
	clock.advance(15.0)
	assert_float(order.remaining_ratio(clock.now_unix())).is_equal(0.5)
	clock.advance(100.0)
	assert_float(order.remaining_ratio(clock.now_unix())).is_equal(0.0)


func test_conditions_change_rate_and_pay_of_new_orders() -> void:
	var clock: FakeClock = FakeClock.new(START)
	var board: OrderBoard = _board(clock)
	board.set_conditions(OrderConditions.new(0.5, 2.0, 1.0))
	clock.advance(8.0)
	var order: Order = board.try_spawn(clock.now_unix())
	assert_float(order.pay.to_float()).is_equal((20.0 + 8.0 * order.distance) * 2.0)
	# El siguiente sale a la mitad del intervalo.
	clock.advance(4.0)
	assert_object(board.try_spawn(clock.now_unix())).is_not_null()
	# Sin condiciones vuelve el intervalo normal (el turno ya agendado no cambia).
	board.set_conditions(null)
	clock.advance(4.0)
	assert_object(board.try_spawn(clock.now_unix())).is_not_null()
	clock.advance(4.0)
	assert_object(board.try_spawn(clock.now_unix())).is_null()


func test_spawn_extra_ignores_turn_and_cap() -> void:
	var clock: FakeClock = FakeClock.new(START)
	var board: OrderBoard = _board(clock)
	for i: int in 5:
		assert_object(board.spawn_extra(clock.now_unix())).is_not_null()
	assert_int(board.visible_count()).is_equal(5)
	var order: Order = board.spawn_extra(clock.now_unix())
	assert_bool(order.is_special()).is_false()
	order.passenger_id = "aurelio"
	assert_bool(order.is_special()).is_true()


func test_claims_mark_who_goes_for_an_order() -> void:
	var clock: FakeClock = FakeClock.new(START)
	var board: OrderBoard = _board(clock)
	clock.advance(8.0)
	var order: Order = board.try_spawn(clock.now_unix())
	assert_bool(board.claim(order.id, "player")).is_true()
	assert_bool(board.claim(order.id, "player")).is_true()
	assert_bool(board.is_contested(order.id)).is_false()
	assert_bool(board.claim(order.id, "rival")).is_true()
	assert_bool(board.is_contested(order.id)).is_true()
	assert_array(board.claimants(order.id)).contains_exactly(["player", "rival"])
	assert_bool(board.is_claimed_by(order.id, "rival")).is_true()
	board.release(order.id, "rival")
	assert_bool(board.is_claimed_by(order.id, "rival")).is_false()
	assert_int(board.visible_count()).is_equal(1)
	assert_bool(board.remove(order.id)).is_true()
	assert_array(board.claimants(order.id)).is_empty()
	assert_bool(board.claim(order.id, "player")).is_false()


func test_claimed_order_lasts_its_time_limit_more() -> void:
	var clock: FakeClock = FakeClock.new(START)
	var board: OrderBoard = _board(clock)
	clock.advance(8.0)
	var order: Order = board.try_spawn(clock.now_unix())
	board.claim(order.id, "player")
	clock.advance(30.0)
	assert_array(board.expire(clock.now_unix())).is_empty()
	clock.advance(order.time_limit_s)
	assert_int(board.expire(clock.now_unix()).size()).is_equal(1)


func test_set_focus_moves_new_orders_near_the_taxi() -> void:
	var clock: FakeClock = FakeClock.new(START)
	var board: OrderBoard = _board(clock)
	board.set_focus(5)
	var order: Order = board.spawn_extra(clock.now_unix())
	# Sin radio en las reglas el foco no limita, pero queda guardado en el generador.
	assert_object(order).is_not_null()
	board.set_focus(-1)
	assert_object(board.spawn_extra(clock.now_unix())).is_not_null()
