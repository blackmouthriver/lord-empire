extends GdUnitTestSuite
## Pruebas de FleetRules: precio creciente de los carros, tope y carros libres.


func test_first_car_costs_base_and_each_one_more() -> void:
	assert_float(FleetRules.next_car_cost(0, 2500.0, 1.35).to_float()).is_equal(2500.0)
	assert_float(FleetRules.next_car_cost(1, 2500.0, 1.35).to_float()).is_equal(3375.0)
	assert_float(FleetRules.next_car_cost(2, 2500.0, 1.35).to_float()).is_equal(4556.0)
	assert_float(FleetRules.next_car_cost(-3, 2500.0, 1.35).to_float()).is_equal(2500.0)


func test_max_cars() -> void:
	assert_bool(FleetRules.can_add_car(4, 5)).is_true()
	assert_bool(FleetRules.can_add_car(5, 5)).is_false()


func test_free_car() -> void:
	assert_bool(FleetRules.has_free_car(2, 1)).is_true()
	assert_bool(FleetRules.has_free_car(2, 2)).is_false()
	assert_bool(FleetRules.has_free_car(0, 0)).is_false()
