extends GdUnitTestSuite
## Integración: dominio por zonas (HU-35). Los viajes suman en el barrio donde terminan, el
## que tiene más controla, los barrios propios pagan y se guardan.


func before_test() -> void:
	Economy.start()
	News.start()
	Business.start()
	Zones.start()


func after_test() -> void:
	Zones.start()
	Business.start()
	News.start()
	Economy.start()


## Centro del barrio district_id en el mapa.
func _in(district_id: String) -> Vector2:
	return World.district_map.district(_index(district_id)).center


func _index(district_id: String) -> int:
	return World.district_map.index_of(district_id)


func test_player_trip_wins_the_district_and_makes_news() -> void:
	var node: int = World.city_graph.nearest_node(_in("polanco"))
	EventBus.trip_completed.emit(Trip.new(Order.new(900, 1, node, 1), 0.0), true)
	assert_int(Zones.board().owner(_index("polanco"))).is_equal(ZoneBoard.Owner.PLAYER)
	assert_bool(Zones.player_owns("polanco")).is_true()
	assert_int(News.pending()).is_greater(0)


func test_rival_takes_a_district_with_more_trips() -> void:
	EventBus.driver_delivered.emit(BigNumber.from_float(10.0), _in("centro"))
	EventBus.rival_delivered.emit(_in("centro"), 0)
	EventBus.rival_delivered.emit(_in("centro"), 0)
	var centro: int = _index("centro")
	assert_int(Zones.board().owner(centro)).is_equal(ZoneBoard.Owner.RIVAL)
	assert_int(Zones.board().trips_to_win(centro)).is_equal(2)


func test_each_rival_company_counts_on_its_own() -> void:
	EventBus.rival_delivered.emit(_in("polanco"), 1)
	EventBus.rival_delivered.emit(_in("polanco"), 1)
	EventBus.rival_delivered.emit(_in("polanco"), 2)
	var polanco: int = _index("polanco")
	assert_int(Zones.board().owner(polanco)).is_equal(ZoneBoard.rival_owner(1))
	assert_int(Zones.board().rival_trips(polanco, 2)).is_equal(1)


func test_owned_districts_pay_every_minute() -> void:
	EventBus.driver_delivered.emit(BigNumber.from_float(10.0), _in("polanco"))
	var before: float = GameState.money.to_float()
	Zones.advance(Config.get_float("zones", "pay_every_s"))
	var expected: float = Config.get_float("zones", "income_per_minute")
	assert_float(GameState.money.to_float() - before).is_equal_approx(expected, 0.01)


func test_bakery_earns_more_in_an_owned_district() -> void:
	assert_float(Zones.bakery_factor()).is_equal(1.0)
	EventBus.driver_delivered.emit(
		BigNumber.from_float(10.0), _in(Config.get_section("zones")["bakery_district"])
	)
	assert_float(Zones.bakery_factor()).is_equal(Config.get_float("zones", "bakery_bonus"))


func test_zones_restore_from_save_data() -> void:
	EventBus.driver_delivered.emit(BigNumber.from_float(10.0), _in("condesa"))
	var data: Dictionary = Zones.board().to_dict()
	Zones.restore(data, 12.0)
	assert_bool(Zones.player_owns("condesa")).is_true()
	assert_float(GameState.zone_pending_s).is_equal(12.0)
	data["owners"] = [9]
	Zones.restore(data, 0.0)
	assert_bool(Zones.player_owns("condesa")).is_false()
