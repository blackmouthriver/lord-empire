extends GdUnitTestSuite
## Pruebas de OrderQueue: heap que devuelve primero el pedido de mayor prioridad.


func _order(order_id: int, pay: float, expires_at: float = 100.0) -> Order:
	var order: Order = Order.new(order_id, 0, 1, 1)
	order.pay = BigNumber.from_float(pay)
	order.expires_at = expires_at
	return order


func test_new_queue_is_empty() -> void:
	var queue: OrderQueue = OrderQueue.new()
	assert_bool(queue.is_empty()).is_true()
	assert_object(queue.pop()).is_null()
	assert_object(queue.peek()).is_null()


func test_pops_highest_pay_first() -> void:
	var queue: OrderQueue = OrderQueue.new()
	queue.insert(_order(1, 40.0))
	queue.insert(_order(2, 90.0))
	queue.insert(_order(3, 60.0))
	assert_int(queue.size()).is_equal(3)
	assert_int(queue.peek().id).is_equal(2)
	assert_int(queue.pop().id).is_equal(2)
	assert_int(queue.pop().id).is_equal(3)
	assert_int(queue.pop().id).is_equal(1)
	assert_bool(queue.is_empty()).is_true()


func test_same_pay_goes_by_soonest_expiry() -> void:
	var queue: OrderQueue = OrderQueue.new()
	queue.insert(_order(1, 50.0, 300.0))
	queue.insert(_order(2, 50.0, 120.0))
	assert_int(queue.pop().id).is_equal(2)


func test_remove_by_id_keeps_heap_order() -> void:
	var queue: OrderQueue = OrderQueue.new()
	for i: int in 8:
		queue.insert(_order(i, 10.0 * ((i * 5) % 8)))
	assert_bool(queue.remove(3)).is_true()
	assert_bool(queue.remove(3)).is_false()
	assert_object(queue.find(3)).is_null()
	var previous: float = INF
	while not queue.is_empty():
		var pay: float = queue.pop().pay.to_float()
		assert_float(pay).is_less_equal(previous)
		previous = pay


func test_sorted_lists_without_emptying() -> void:
	var queue: OrderQueue = OrderQueue.new()
	queue.insert(_order(1, 20.0))
	queue.insert(_order(2, 80.0))
	var sorted: Array[Order] = queue.sorted()
	assert_int(sorted[0].id).is_equal(2)
	assert_int(sorted[1].id).is_equal(1)
	assert_int(queue.size()).is_equal(2)
	assert_int(queue.all().size()).is_equal(2)
