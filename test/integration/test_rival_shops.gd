extends GdUnitTestSuite
## Integración (HU-61): las empresas rivales compran negocios libres del mapa, el jugador se
## los puede quitar pagando más y, al comprar la empresa rival, sus negocios pasan a él.

const HALCON: int = 1


func before_test() -> void:
	Simulation.set_process(false)
	Garage.restore("own", true, 0.0, 0.0, false)
	Profile.restore_name("Mateo Rivas")
	Story.restore(true)
	var levels: Array[int] = Config.get_int_array("career", "stage_levels")
	Progress.restore(levels[levels.size() - 1], 0.0)
	Economy.start()
	Fleet.start()
	Shops.start()
	Zones.start()
	Rivals.start()
	Hegemony.start()
	RivalShops.start()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 61
	RivalShops.set_rng(rng)
	GameState.add_money(BigNumber.from_float(1e8))


func after_test() -> void:
	GameState.player_name = ""
	Story.start()
	Garage.start()
	Progress.start()
	Fleet.start()
	Economy.start()
	Shops.start()
	Zones.start()
	Rivals.start()
	Hegemony.start()
	RivalShops.start()
	Simulation.set_process(true)


func _buy_days(days: int) -> void:
	for i: int in days:
		RivalShops.end_day()


func test_rivals_buy_free_shops_and_the_player_cannot_buy_them() -> void:
	var bought: Array[String] = []
	var listen: Callable = func(shop_id: String, _company: int) -> void: bought.append(shop_id)
	EventBus.rival_bought_shop.connect(listen)
	_buy_days(10)
	EventBus.rival_bought_shop.disconnect(listen)
	assert_array(bought).is_not_empty()
	var shop_id: String = bought[0]
	assert_int(RivalShops.owner_of(shop_id)).is_greater_equal(0)
	assert_bool(Shops.can_buy(shop_id)).is_false()
	assert_int(Shops.level(shop_id)).is_equal(0)


func test_rivals_never_take_the_player_shops() -> void:
	for spec: ShopSpec in Shops.catalog.shops():
		Shops.buy(spec.id)
	_buy_days(10)
	assert_int(GameState.rival_shops.size()).is_equal(0)


func test_out_rivals_do_not_buy() -> void:
	for index: int in Rivals.companies().size():
		Hegemony.standing(index).defeated = true
	_buy_days(10)
	assert_int(GameState.rival_shops.size()).is_equal(0)


func test_player_takes_a_shop_over_paying_more() -> void:
	GameState.rival_shops["fruit"] = HALCON
	var cost: float = RivalShops.takeover_cost("fruit")
	assert_float(cost).is_greater(Shops.catalog.find("fruit").cost)
	var money: float = GameState.money.to_float()
	assert_bool(RivalShops.take_over("fruit")).is_true()
	assert_float(money - GameState.money.to_float()).is_equal_approx(cost, 0.01)
	assert_int(Shops.level("fruit")).is_equal(1)
	assert_int(RivalShops.owner_of("fruit")).is_equal(-1)
	assert_bool(RivalShops.take_over("fruit")).is_false()


func test_buying_the_rival_company_brings_its_shops() -> void:
	GameState.rival_shops["gas"] = HALCON
	GameState.rival_shops["flowers"] = 2
	Hegemony.standing(HALCON).defeated = true
	assert_bool(Hegemony.buy(HALCON)).is_true()
	assert_int(Shops.level("gas")).is_equal(1)
	assert_int(RivalShops.owner_of("flowers")).is_equal(2)


func test_rival_shops_are_saved() -> void:
	SaveGame.set_storage(MemorySaveStorage.new())
	GameState.rival_shops["tv"] = HALCON
	assert_bool(SaveGame.save_game()).is_true()
	RivalShops.start()
	SaveGame.load_game()
	assert_int(RivalShops.owner_of("tv")).is_equal(HALCON)
	RivalShops.restore({"nada": 1, "fruit": 99, "gas": "x"})
	assert_int(GameState.rival_shops.size()).is_equal(0)
