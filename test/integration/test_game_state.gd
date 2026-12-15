extends GdUnitTestSuite
## Integración: GameState cambia el dinero y avisa por el EventBus.


func before_test() -> void:
	GameState.money = BigNumber.zero()


func test_add_money_emits_event() -> void:
	var received: Array[BigNumber] = []
	var listener: Callable = func(total: BigNumber) -> void: received.append(total)
	EventBus.money_changed.connect(listener)
	GameState.add_money(BigNumber.from_float(250.0))
	EventBus.money_changed.disconnect(listener)
	assert_int(received.size()).is_equal(1)
	assert_float(received[0].to_float()).is_equal_approx(250.0, 0.001)


func test_cannot_spend_more_than_owned() -> void:
	GameState.add_money(BigNumber.from_float(100.0))
	assert_bool(GameState.try_spend(BigNumber.from_float(150.0))).is_false()
	assert_float(GameState.money.to_float()).is_equal_approx(100.0, 0.001)
	assert_bool(GameState.try_spend(BigNumber.from_float(40.0))).is_true()
	assert_float(GameState.money.to_float()).is_equal_approx(60.0, 0.001)
