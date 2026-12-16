extends GdUnitTestSuite
## Pruebas de RivalPersonality: lectura de config, juego limpio y viajes que le interesan.


func _data() -> Dictionary:
	return {"decision_s": 3, "efficiency": 0.5, "min_distance": 4}


func _order(distance: int, created_at: float) -> Order:
	var order: Order = Order.new(1, 0, 1, distance)
	order.created_at = created_at
	return order


func test_reads_config() -> void:
	var personality: RivalPersonality = RivalPersonality.from_dict("conservative", _data())
	assert_str(personality.id).is_equal("conservative")
	assert_float(personality.decision_s).is_equal(3.0)
	assert_float(personality.efficiency).is_equal(0.5)
	assert_int(personality.min_distance).is_equal(4)


func test_rejects_bad_config() -> void:
	assert_object(RivalPersonality.from_dict("x", {})).is_null()
	var data: Dictionary = _data()
	data["efficiency"] = 1.5
	assert_object(RivalPersonality.from_dict("x", data)).is_null()
	data = _data()
	data["decision_s"] = 0
	assert_object(RivalPersonality.from_dict("x", data)).is_null()
	assert_object(RivalPersonality.from_dict("", _data())).is_null()


func test_is_valid() -> void:
	assert_bool(RivalPersonality.from_dict("a", _data()).is_valid()).is_true()
	assert_bool(RivalPersonality.new().is_valid()).is_false()


func test_player_sees_orders_first() -> void:
	var personality: RivalPersonality = RivalPersonality.from_dict("a", _data())
	assert_bool(personality.wants(_order(5, 100.0), 105.0, 8.0)).is_false()
	assert_bool(personality.wants(_order(5, 100.0), 108.0, 8.0)).is_true()


func test_only_long_enough_trips() -> void:
	var personality: RivalPersonality = RivalPersonality.from_dict("a", _data())
	assert_bool(personality.wants(_order(3, 0.0), 50.0, 8.0)).is_false()
	assert_bool(personality.wants(_order(4, 0.0), 50.0, 8.0)).is_true()
	assert_bool(personality.wants(null, 50.0, 8.0)).is_false()


func test_agent_settings() -> void:
	var settings: Dictionary = RivalPersonality.from_dict("a", _data()).agent_settings(1.5, 0.48)
	assert_float(settings["decision_s"]).is_equal(3.0)
	assert_float(settings["efficiency"]).is_equal(0.5)
	assert_float(settings["seconds_per_unit"]).is_equal(1.5)
	assert_float(settings["fuel_cost_per_block"]).is_equal(0.48)


func test_never_takes_a_recurring_passenger() -> void:
	var personality: RivalPersonality = RivalPersonality.from_dict("a", _data())
	var order: Order = _order(9, 0.0)
	order.passenger_id = "aurelio"
	assert_bool(personality.wants(order, 50.0, 8.0)).is_false()


func test_reads_shop_aggression() -> void:
	assert_float(RivalPersonality.from_dict("x", _data()).shop_aggression).is_equal(1.0)
	var data: Dictionary = _data()
	data["shop_aggression"] = 1.5
	assert_float(RivalPersonality.from_dict("x", data).shop_aggression).is_equal(1.5)
	data["shop_aggression"] = -1
	assert_object(RivalPersonality.from_dict("x", data)).is_null()
