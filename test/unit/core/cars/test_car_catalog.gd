extends GdUnitTestSuite
## Pruebas de CarCatalog: orden de la gama, reglas para alquilar y cobro de la renta.


func _car(car_id: String, fee: float, rent: float) -> Dictionary:
	return {
		"id": car_id,
		"name_key": "CAR_" + car_id.to_upper(),
		"entry_fee": fee,
		"rent_per_minute": rent,
		"seconds_per_unit": 1.5,
		"tank_liters": 6,
		"fuel_per_unit": 0.12,
		"wear_per_trip": 0.02,
	}


func _catalog() -> CarCatalog:
	return CarCatalog.from_list(
		[_car("exec", 3000, 35), _car("compact", 30, 10), "basura", _car("sedan", 400, 16)]
	)


func test_cars_go_from_cheapest_to_most_expensive() -> void:
	var ids: Array[String] = []
	for spec: CarSpec in _catalog().cars():
		ids.append(spec.id)
	assert_array(ids).contains_exactly(["compact", "sedan", "exec"])
	assert_str(_catalog().cheapest().id).is_equal("compact")


func test_find() -> void:
	assert_float(_catalog().find("sedan").entry_fee).is_equal(400.0)
	assert_object(_catalog().find("nada")).is_null()
	assert_object(CarCatalog.from_list([]).cheapest()).is_null()


func test_start_budget_only_rents_the_cheapest() -> void:
	var catalog: CarCatalog = _catalog()
	assert_int(catalog.check_rent("compact", "", 50.0, 0.0)).is_equal(CarCatalog.RentCheck.OK)
	assert_int(catalog.check_rent("sedan", "", 50.0, 0.0)).is_equal(CarCatalog.RentCheck.NO_MONEY)
	assert_int(catalog.check_rent("exec", "", 50.0, 0.0)).is_equal(CarCatalog.RentCheck.NO_MONEY)


func test_cannot_switch_with_debt_or_to_same_car() -> void:
	var catalog: CarCatalog = _catalog()
	assert_int(catalog.check_rent("sedan", "compact", 9000.0, 5.0)).is_equal(
		CarCatalog.RentCheck.IN_DEBT
	)
	assert_int(catalog.check_rent("compact", "compact", 9000.0, 0.0)).is_equal(
		CarCatalog.RentCheck.SAME_CAR
	)
	assert_int(catalog.check_rent("nada", "", 9000.0, 0.0)).is_equal(CarCatalog.RentCheck.UNKNOWN)


func test_rent_is_charged_per_minute() -> void:
	var charge: RentCharge = CarCatalog.charge_rent(100.0, 0.0, 10.0, 30.0)
	assert_float(charge.paid).is_equal(5.0)
	assert_float(charge.debt).is_equal(0.0)


func test_missing_money_becomes_debt_and_is_paid_later() -> void:
	var charge: RentCharge = CarCatalog.charge_rent(2.0, 0.0, 10.0, 60.0)
	assert_float(charge.paid).is_equal(2.0)
	assert_float(charge.debt).is_equal(8.0)
	var later: RentCharge = CarCatalog.charge_rent(100.0, charge.debt, 10.0, 6.0)
	assert_float(later.paid).is_equal(9.0)
	assert_float(later.debt).is_equal(0.0)
