extends GdUnitTestSuite
## Integración (HU-80): los negocios venden según barrio, competencia, hora y noticias; tienen
## arriendo; guardan la ganancia por día; y cada uno se paga en un tiempo razonable.


func before_test() -> void:
	Economy.start()
	Trips.start()
	Progress.restore(Config.get_int_array("career", "stage_levels")[5], 0.0)
	Shops.start()
	RivalShops.start()
	Zones.start()
	CityNews.start()
	Weather.start()
	GameState.add_money(BigNumber.from_float(1e7))
	Shops.buy("fruit")


func after_test() -> void:
	Shops.start()
	RivalShops.start()
	Zones.start()
	CityNews.start()
	Weather.start()
	Progress.start()
	Trips.start()
	Economy.start()


func _district(shop_id: String) -> int:
	var spec: ShopSpec = Shops.catalog.find(shop_id)
	return World.district_map.index_at(World.city_graph.node_position(spec.node))


## Otro negocio del catálogo en el mismo barrio que shop_id; "" si no hay.
func _neighbour(shop_id: String) -> String:
	for spec: ShopSpec in Shops.catalog.shops():
		if spec.id != shop_id and _district(spec.id) == _district(shop_id):
			return spec.id
	return ""


func test_owning_the_district_sells_more() -> void:
	var before: float = Shops.demand("fruit")
	Zones.board().add_player(_district("fruit"))
	assert_float(Shops.demand("fruit")).is_greater(before)
	Zones.start()
	Zones.board().add_rival(_district("fruit"), 0)
	assert_float(Shops.demand("fruit")).is_less(before)


func test_rival_shops_nearby_hurt_more_with_high_prices() -> void:
	var other: String = _neighbour("fruit")
	if other.is_empty():
		return
	var alone: float = Shops.demand("fruit")
	GameState.rival_shops[other] = 0
	var normal: float = Shops.demand("fruit")
	Shops.set_price("fruit", ShopRules.Price.HIGH)
	var high: float = Shops.demand("fruit")
	assert_float(normal).is_less(alone)
	assert_float(high).is_less(normal)
	assert_int(Shops.demand_parts("fruit")["competitors"]).is_equal(1)


func test_peak_hours_change_the_demand() -> void:
	var day_s: float = Housing.day_seconds()
	Weather.restore(8.0 / 24.0 * day_s)
	var morning: float = Shops.demand("fruit")
	Weather.restore(15.0 / 24.0 * day_s)
	var afternoon: float = Shops.demand("fruit")
	assert_float(morning).is_greater(afternoon)
	assert_float(Shops.demand("fruit", false)).is_between(afternoon, morning)


func test_books_include_rent_and_can_lose_money() -> void:
	var books: ShopLedger = ShopStaff.ledger("fruit", 3600.0)
	assert_float(books.rent).is_greater(0.0)
	# Mal manejado: todos los empleados, precio bajo, barrio rival, fuera de hora y una marcha.
	for i: int in Shops.rules().max_employees:
		ShopStaff.hire_employee("fruit")
	Shops.set_price("fruit", ShopRules.Price.LOW)
	Zones.board().add_rival(_district("fruit"), 0)
	Weather.restore(15.0 / 24.0 * Housing.day_seconds())
	CityNews.call("_begin", CityEvent.new(CityEvent.Kind.PROTEST, _district("fruit"), 600.0))
	assert_float(Shops.demand_parts("fruit")["news"]).is_less(1.0)
	assert_float(ShopStaff.ledger("fruit", 3600.0).net()).is_less(0.0)


func test_profit_is_kept_per_day() -> void:
	Shops.advance(Config.get_float("businesses", "pay_every_s"))
	var series: Array[float] = GameState.shop_history.series("fruit")
	assert_int(series.size()).is_equal(1)
	assert_float(series[0]).is_not_equal(0.0)
	EventBus.city_day_ended.emit()
	assert_int(GameState.shop_history.series("fruit").size()).is_equal(2)


func test_every_shop_pays_back_in_a_reasonable_time() -> void:
	var limits: Array[int] = Config.get_int_array("businesses", "payback_hours")
	for spec: ShopSpec in Shops.catalog.shops():
		var hours: float = Shops.rules().payback_hours(spec)
		assert_float(hours).override_failure_message(spec.id).is_between(limits[0], limits[1])
