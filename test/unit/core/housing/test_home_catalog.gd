extends GdUnitTestSuite
## Pruebas de HomeCatalog: mudarse, comprar y cobrar la renta por día.

const DAY_S: float = 600.0


func _catalog() -> HomeCatalog:
	return (
		HomeCatalog
		. from_list(
			[
				{"id": "room", "name_key": "R", "node": 1, "rent_per_day": 40, "buy_cost": 0},
				{"id": "flat", "name_key": "F", "node": 2, "rent_per_day": 150, "buy_cost": 12000},
				{"id": "villa", "name_key": "V", "node": 3, "rent_per_day": 0, "buy_cost": 90000},
				{"id": "roto"},
			]
		)
	)


func _none() -> Array[String]:
	return []


func test_from_list_keeps_order_and_skips_bad() -> void:
	var ids: Array[String] = []
	for home: HomeSpec in _catalog().homes():
		ids.append(home.id)
	assert_array(ids).contains_exactly(["room", "flat", "villa"])
	assert_str(_catalog().first().id).is_equal("room")
	assert_object(HomeCatalog.from_list([]).first()).is_null()


func test_find() -> void:
	assert_object(_catalog().find("flat")).is_not_null()
	assert_object(_catalog().find("castle")).is_null()


func test_check_move() -> void:
	var catalog: HomeCatalog = _catalog()
	var ok: HomeCatalog.MoveCheck = catalog.check_move("flat", "room", _none(), 150.0, 0.0)
	assert_int(ok).is_equal(HomeCatalog.MoveCheck.OK)
	var poor: HomeCatalog.MoveCheck = catalog.check_move("flat", "room", _none(), 149.0, 0.0)
	assert_int(poor).is_equal(HomeCatalog.MoveCheck.NO_MONEY)
	var debt: HomeCatalog.MoveCheck = catalog.check_move("flat", "room", _none(), 999.0, 5.0)
	assert_int(debt).is_equal(HomeCatalog.MoveCheck.IN_DEBT)
	var same: HomeCatalog.MoveCheck = catalog.check_move("room", "room", _none(), 999.0, 0.0)
	assert_int(same).is_equal(HomeCatalog.MoveCheck.SAME_HOME)
	var villa: HomeCatalog.MoveCheck = catalog.check_move("villa", "room", _none(), 1.0e6, 0.0)
	assert_int(villa).is_equal(HomeCatalog.MoveCheck.NOT_FOR_RENT)
	var unknown: HomeCatalog.MoveCheck = catalog.check_move("castle", "room", _none(), 0.0, 0.0)
	assert_int(unknown).is_equal(HomeCatalog.MoveCheck.UNKNOWN)


func test_moving_to_an_owned_home_is_free() -> void:
	var owned: Array[String] = ["villa"]
	var check: HomeCatalog.MoveCheck = _catalog().check_move("villa", "room", owned, 0.0, 9.0)
	assert_int(check).is_equal(HomeCatalog.MoveCheck.OK)


func test_check_buy() -> void:
	var catalog: HomeCatalog = _catalog()
	var owned: Array[String] = ["flat"]
	assert_int(catalog.check_buy("villa", _none(), 90000.0)).is_equal(HomeCatalog.BuyCheck.OK)
	assert_int(catalog.check_buy("villa", _none(), 100.0)).is_equal(HomeCatalog.BuyCheck.NO_MONEY)
	assert_int(catalog.check_buy("flat", owned, 1.0e6)).is_equal(HomeCatalog.BuyCheck.OWNED)
	var room: HomeCatalog.BuyCheck = catalog.check_buy("room", _none(), 1.0e6)
	assert_int(room).is_equal(HomeCatalog.BuyCheck.NOT_FOR_SALE)
	assert_int(catalog.check_buy("castle", _none(), 0.0)).is_equal(HomeCatalog.BuyCheck.UNKNOWN)


func test_charge_rent_per_day_and_debt() -> void:
	var half_day: RentCharge = HomeCatalog.charge_rent(1000.0, 0.0, 40.0, DAY_S, DAY_S / 2.0)
	assert_float(half_day.paid).is_equal_approx(20.0, 0.0001)
	assert_float(half_day.debt).is_equal(0.0)
	var short: RentCharge = HomeCatalog.charge_rent(10.0, 5.0, 40.0, DAY_S, DAY_S / 2.0)
	assert_float(short.paid).is_equal(10.0)
	assert_float(short.debt).is_equal_approx(15.0, 0.0001)
	var no_day: RentCharge = HomeCatalog.charge_rent(10.0, 0.0, 40.0, 0.0, 60.0)
	assert_float(no_day.paid).is_equal(0.0)


func test_knows_all() -> void:
	var owned: Array[String] = ["flat"]
	assert_bool(_catalog().knows_all("room", owned)).is_true()
	assert_bool(_catalog().knows_all("castle", owned)).is_false()
	var bad: Array[String] = ["castle"]
	assert_bool(_catalog().knows_all("room", bad)).is_false()
