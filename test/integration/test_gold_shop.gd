extends GdUnitTestSuite
## Integración: usos de los lingotes (HU-64) con GoldShop, Garage, Economy y Offline.


func before_test() -> void:
	GoldShop.start()
	Garage.restore("own", true, 0.0, 0.5, false)
	Economy.start()
	GameState.gold_bars = 100


func after_test() -> void:
	GoldShop.start()
	Garage.start()
	Economy.start()
	GameState.gold_bars = 0


func test_instant_repair_spends_gold_and_fixes_the_cab() -> void:
	GameState.broken = true
	assert_bool(GoldShop.instant_repair()).is_true()
	assert_bool(GameState.broken).is_false()
	assert_float(GameState.wear).is_equal(0.0)
	assert_int(GameState.gold_bars).is_equal(100 - GoldShop.rules().repair_cost)
	assert_bool(GoldShop.can_repair()).is_false()


func test_instant_refuel_fills_the_tank_anywhere() -> void:
	GameState.fuel = 0.5
	GameState.stranded = true
	assert_bool(GoldShop.instant_refuel()).is_true()
	assert_float(GameState.fuel).is_equal(Economy.tank_liters())
	assert_bool(GameState.stranded).is_false()
	assert_bool(GoldShop.can_refuel()).is_false()


func test_nothing_is_free_without_gold() -> void:
	GameState.gold_bars = 0
	GameState.fuel = 0.5
	assert_bool(GoldShop.instant_refuel()).is_false()
	assert_bool(GoldShop.instant_repair()).is_false()
	assert_bool(GoldShop.buy_offline_hour()).is_false()
	assert_bool(GoldShop.buy_paint("cdmx")).is_false()
	assert_str(GameState.taxi_paint).is_equal(GoldShop.rules().default_paint())


func test_offline_hours_grow_until_the_cap() -> void:
	GameState.gold_bars = 100000
	var first: int = GoldShop.offline_hour_cost()
	assert_bool(GoldShop.buy_offline_hour()).is_true()
	assert_int(GoldShop.offline_hour_cost()).is_greater(first)
	while GoldShop.offline_hour_cost() >= 0:
		assert_bool(GoldShop.buy_offline_hour()).is_true()
	assert_int(GoldShop.extra_offline_hours()).is_equal(GoldShop.rules().offline_max_extra_hours)
	assert_bool(GoldShop.buy_offline_hour()).is_false()


func test_paint_is_bought_once_then_switched_for_free() -> void:
	var cost: int = GoldShop.rules().paint_cost("cdmx")
	assert_bool(GoldShop.buy_paint("cdmx")).is_true()
	assert_str(GameState.taxi_paint).is_equal("cdmx")
	assert_bool(GoldShop.buy_paint("classic")).is_true()
	assert_bool(GoldShop.buy_paint("cdmx")).is_true()
	assert_int(GameState.gold_bars).is_equal(100 - cost)
	(
		assert_bool(GoldShop.paint_color().is_equal_approx(GoldShop.rules().paint_color("cdmx")))
		. is_true()
	)


func test_restore_drops_unknown_paints() -> void:
	GoldShop.restore(99, ["cdmx", "rainbow"], "rainbow")
	assert_array(GameState.owned_paints).contains_exactly(["classic", "cdmx"])
	assert_str(GameState.taxi_paint).is_equal("classic")
	assert_int(GameState.gold_offline_hours).is_equal(GoldShop.rules().offline_max_extra_hours)
