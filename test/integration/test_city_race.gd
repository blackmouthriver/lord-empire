extends GdUnitTestSuite
## Integración (HU-77 a HU-79): todas las empresas pelean la ciudad, el jugador puede perderla
## y funda su empresa al comprar el primer taxi propio.

const HALCON: int = 1
const VALLE: int = 2


func before_test() -> void:
	Simulation.set_process(false)
	Progress.start()
	Garage.restore("own", true, 0.0, 0.0, false)
	Profile.restore_name("Mateo Rivas")
	Story.restore(true)
	var levels: Array[int] = Config.get_int_array("career", "stage_levels")
	Progress.restore(levels[levels.size() - 1], 0.0)
	Economy.start()
	Fleet.start()
	Zones.start()
	Rivals.start()
	Hegemony.start()
	RivalShops.start()
	Shops.start()
	CityRace.start()
	Founding.start()
	Headquarters.start()
	News.start()


func after_test() -> void:
	GameState.player_name = ""
	GameState.has_hired_before = false
	Story.start()
	Garage.start()
	Progress.start()
	Fleet.start()
	Economy.start()
	Zones.start()
	Rivals.start()
	Hegemony.start()
	RivalShops.start()
	Shops.start()
	CityRace.start()
	Founding.start()
	Headquarters.start()
	Simulation.set_process(true)


func _end_days(days: int) -> void:
	for i: int in days:
		Hegemony.advance(Housing.day_seconds())


## La empresa rival index se queda con todos los barrios y negocios de la ciudad.
func _rival_owns_all(index: int) -> void:
	for district: int in Zones.board().district_count:
		for i: int in 3:
			Zones.board().add_rival(district, index)
	for spec: ShopSpec in Shops.catalog.shops():
		GameState.rival_shops[spec.id] = index


func test_shares_count_districts_and_shops() -> void:
	Zones.board().add_player(0)
	var first: ShopSpec = Shops.catalog.shops()[0]
	GameState.rival_shops[first.id] = HALCON
	var shares: PackedFloat32Array = CityRace.shares()
	assert_int(shares.size()).is_equal(Rivals.company_count() + 1)
	assert_float(shares[0]).is_greater(shares[HALCON + 1])
	assert_float(shares[HALCON + 1]).is_greater(0.0)
	assert_int(CityRace.shop_count(HALCON)).is_equal(1)
	assert_float(CityRace.company_value(HALCON)).is_greater_equal(first.cost)


func test_trend_compares_with_yesterday() -> void:
	_end_days(1)
	Zones.board().add_player(0)
	assert_float(CityRace.trend(0)).is_greater(0.0)
	assert_float(CityRace.trend(HALCON + 1)).is_equal(0.0)


func test_rivals_take_districts_from_each_other_with_news() -> void:
	var before: int = News.pending()
	Zones.board().add_rival(0, HALCON)
	EventBus.zone_owner_changed.emit(0, ZoneBoard.rival_owner(HALCON), ZoneBoard.Owner.NONE)
	Zones.board().add_rival(0, VALLE)
	Zones.board().add_rival(0, VALLE)
	EventBus.zone_owner_changed.emit(0, ZoneBoard.rival_owner(VALLE), ZoneBoard.rival_owner(HALCON))
	assert_int(News.pending()).is_greater(before)
	assert_int(Zones.board().owner(0)).is_equal(ZoneBoard.rival_owner(VALLE))


func test_a_bigger_rival_can_take_a_shop_from_a_smaller_one() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	RivalShops.set_rng(rng)
	# La sección es la misma de Config: se cambia solo durante la prueba.
	var section: Dictionary = Config.get_section("rival")
	var steal: float = section["shop_steal_chance"]
	var buy: float = section["shop_buy_chance"]
	section["shop_steal_chance"] = 1.0
	section["shop_buy_chance"] = 0.0
	for district: int in Zones.board().district_count:
		Zones.board().add_rival(district, 0)
	var shop: String = Shops.catalog.shops()[0].id
	GameState.rival_shops[shop] = HALCON
	var taken: Array = []
	var listen: Callable = func(id: String, taker: int, victim: int) -> void:
		taken.append([id, taker, victim])
	EventBus.rival_took_shop.connect(listen)
	RivalShops.end_day()
	EventBus.rival_took_shop.disconnect(listen)
	section["shop_steal_chance"] = steal
	section["shop_buy_chance"] = buy
	assert_int(RivalShops.owner_of(shop)).is_equal(0)
	assert_array(taken).contains([[shop, 0, HALCON]])


func test_player_loses_the_city_when_a_rival_dominates() -> void:
	GameState.has_hired_before = true
	Headquarters.restore(2)
	Zones.board().add_player(1)
	var lost: Array[bool] = []
	var listen: Callable = func() -> void: lost.append(true)
	EventBus.city_lost.connect(listen)
	_rival_owns_all(0)
	var days: int = int(Config.get_float("city_race", "defeat_days"))
	_end_days(days - 1)
	assert_bool(GameState.player_standing.in_danger()).is_true()
	assert_int(CityRace.days_left()).is_equal(1)
	assert_float(CityRace.player_danger()).is_greater(0.0)
	_end_days(1)
	EventBus.city_lost.disconnect(listen)
	assert_array(lost).has_size(1)
	assert_int(GameState.hq_level).is_equal(0)
	assert_int(Zones.board().player_count()).is_equal(0)
	assert_int(CityRace.summary()["losses"]).is_equal(1)


func test_no_danger_before_the_company_exists() -> void:
	_rival_owns_all(0)
	_end_days(int(Config.get_float("city_race", "defeat_days")) + 1)
	assert_int(GameState.player_standing.losses).is_equal(0)


func test_first_own_taxi_asks_to_found_the_company() -> void:
	Garage.restore("compact", false, 0.0, 0.0, false)
	var asked: Array[bool] = []
	var listen: Callable = func() -> void: asked.append(true)
	EventBus.founding_ready.connect(listen)
	GameState.car_owned = true
	EventBus.own_taxi_bought.emit()
	EventBus.founding_ready.disconnect(listen)
	assert_array(asked).has_size(1)
	assert_bool(Founding.is_due()).is_true()
	assert_str(Founding.suggested_name()).contains("Rivas")
	assert_bool(Founding.found("Taxis Rivas", 1)).is_true()
	assert_bool(Founding.is_due()).is_false()
	assert_str(Founding.company_name()).is_equal("Taxis Rivas")
	assert_str(Founding.founded_text()).is_not_empty()


func test_race_and_founding_are_saved() -> void:
	SaveGame.set_storage(MemorySaveStorage.new())
	Founding.found("Taxis Rivas", 3)
	GameState.player_standing.danger_days = 2
	assert_bool(SaveGame.save_game()).is_true()
	Founding.start()
	CityRace.start()
	SaveGame.load_game()
	SaveGame.set_storage(FileSaveStorage.new())
	assert_str(Founding.company_name()).is_equal("Taxis Rivas")
	assert_int(Founding.logo()).is_equal(3)
	assert_int(GameState.player_standing.danger_days).is_equal(2)
