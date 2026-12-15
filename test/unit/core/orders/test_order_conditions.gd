extends GdUnitTestSuite
## Pruebas de OrderConditions: cambios del clima en los pedidos y en el tablero.


func test_apply_changes_pay_and_time() -> void:
	var order: Order = Order.new(1, 0, 1, 3)
	order.pay = BigNumber.from_float(100.0)
	order.time_limit_s = 20.0
	OrderConditions.new(0.7, 1.3, 1.5).apply(order)
	assert_float(order.pay.to_float()).is_equal(130.0)
	assert_float(order.time_limit_s).is_equal(30.0)


func test_defaults_change_nothing_and_bad_values_are_clamped() -> void:
	var normal: OrderConditions = OrderConditions.new()
	assert_float(normal.spawn_factor).is_equal(1.0)
	var bad: OrderConditions = OrderConditions.new(-1.0, -1.0, 0.0)
	assert_float(bad.spawn_factor).is_greater(0.0)
	assert_float(bad.pay_factor).is_equal(0.0)
	assert_float(bad.time_factor).is_greater(0.0)
