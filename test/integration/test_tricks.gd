extends GdUnitTestSuite
## Integración (HU-42): las trampas de Salgado llegan con un rumor, se pueden parar con una
## defensa y, si no, bajan la reputación, se llevan un conductor o cierran un negocio.

const SHOP: String = "mechanic"


func before_test() -> void:
	Economy.start()
	Fleet.start()
	Shops.start()
	Hegemony.start()
	Tricks.start()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 42
	Tricks.set_rng(rng)
	GameState.add_money(BigNumber.from_float(1e6))
	GameState.reputation = 50
	var levels: Array[int] = Config.get_int_array("career", "stage_levels")
	Progress.restore(levels[2], 0.0)


func after_test() -> void:
	Garage.start()
	Tricks.start()
	Shops.start()
	Fleet.start()
	Economy.start()
	Progress.start()
	GameState.has_hired_before = false


func _trick(kind: RivalTrick.Kind, target: String = "") -> void:
	GameState.rival_trick = RivalTrick.new(kind, 1, target)


func test_rumor_comes_before_the_trick() -> void:
	for day: int in 30:
		Tricks.end_day()
		if Tricks.pending() != null:
			break
	assert_object(Tricks.pending()).is_not_null()
	assert_int(Tricks.pending().days_left).is_greater(0)


func test_no_tricks_before_min_stage() -> void:
	Progress.restore(1, 0.0)
	for day: int in 30:
		Tricks.end_day()
	assert_object(Tricks.pending()).is_null()


func test_fake_reviews_lower_reputation_with_a_cap() -> void:
	_trick(RivalTrick.Kind.FAKE_REVIEWS)
	Tricks.end_day()
	assert_int(GameState.reputation).is_equal(
		50 - int(Config.get_float("tricks", "fake_reviews_loss"))
	)
	GameState.reputation = 10
	_trick(RivalTrick.Kind.FAKE_REVIEWS)
	Tricks.end_day()
	assert_int(GameState.reputation).is_greater_equal(8)


func test_defense_stops_the_trick() -> void:
	_trick(RivalTrick.Kind.FAKE_REVIEWS)
	var money: float = GameState.money.to_float()
	assert_bool(Tricks.defend()).is_true()
	assert_bool(Tricks.defend()).is_false()
	assert_float(money - GameState.money.to_float()).is_equal_approx(
		Config.get_float("tricks", "ad_cost"), 0.01
	)
	Tricks.end_day()
	assert_int(GameState.reputation).is_equal(50)


func test_poach_takes_one_fleet_driver() -> void:
	Garage.restore("own", true, 0.0, 0.0, false)
	for i: int in 2:
		assert_bool(Fleet.buy_car()).is_true()
		assert_bool(Fleet.hire_driver()).is_true()
	_trick(RivalTrick.Kind.POACH_DRIVER)
	Tricks.end_day()
	assert_int(Fleet.driver_count()).is_equal(1)


func test_lawsuit_closes_a_shop_for_some_days() -> void:
	GameState.shops[SHOP] = {"level": 1, "price": ShopRules.Price.NORMAL, "manager": ""}
	_trick(RivalTrick.Kind.LAWSUIT, SHOP)
	Tricks.end_day()
	assert_bool(Tricks.is_closed(SHOP)).is_true()
	for day: int in int(Config.get_float("tricks", "lawsuit_days")):
		GameState.rival_trick = null
		Tricks.end_day()
	assert_bool(Tricks.is_closed(SHOP)).is_false()


func test_tricks_are_saved() -> void:
	SaveGame.set_storage(MemorySaveStorage.new())
	GameState.shops[SHOP] = {"level": 1, "price": ShopRules.Price.NORMAL, "manager": ""}
	_trick(RivalTrick.Kind.LAWSUIT, SHOP)
	Tricks.defend()
	assert_bool(SaveGame.save_game()).is_true()
	Tricks.start()
	SaveGame.load_game()
	assert_int(Tricks.pending().kind).is_equal(RivalTrick.Kind.LAWSUIT)
	assert_bool(Tricks.pending().defended).is_true()
