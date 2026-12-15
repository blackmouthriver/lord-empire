extends GdUnitTestSuite
## Integración (HU-60): las noticias de tráfico cambian el peso de las calles, las marchas
## quitan pedidos de un barrio y la bolsa solo sale en el noticiero.


func before_test() -> void:
	CityNews.start()
	News.start()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 60
	CityNews.set_rng(rng)


func after_test() -> void:
	CityNews.start()
	News.start()


func _begin(kind: CityEvent.Kind, target: int) -> CityEvent:
	var event: CityEvent = CityEvent.new(kind, target, 60.0, 5)
	CityNews.call("_begin", event)
	return event


func test_traffic_slows_its_street_until_it_ends() -> void:
	var street: Street = World.city_graph.streets()[0]
	var before: float = street.weight
	_begin(CityEvent.Kind.TRAFFIC, 0)
	assert_float(street.weight).is_greater(before)
	assert_int(News.pending()).is_greater(0)
	CityNews.advance(60.0)
	assert_array(CityNews.active()).is_empty()
	assert_float(street.weight).is_equal_approx(before, 0.001)


func test_protest_removes_free_orders_of_its_district() -> void:
	var board: OrderBoard = GameState.order_board
	var order: Order = board.spawn_extra(Services.clock.now_unix())
	var district: int = World.district_map.index_at(
		World.city_graph.node_grid_position(order.origin)
	)
	_begin(CityEvent.Kind.PROTEST, district)
	assert_bool(CityNews.is_protest(district)).is_true()
	assert_object(board.find(order.id)).is_null()


func test_stock_news_only_goes_to_the_ticker() -> void:
	_begin(CityEvent.Kind.STOCK, 0)
	assert_int(News.pending()).is_equal(1)
	assert_str(News.next_text()).contains("5")


func test_hourly_chance_and_cap() -> void:
	var cap: int = int(Config.get_float("city_news", "max_active"))
	for i: int in cap + 2:
		CityNews.try_start(true)
	assert_int(CityNews.active().size()).is_equal(cap)
