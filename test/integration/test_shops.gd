extends GdUnitTestSuite
## Integración: negocios de barrio (HU-37). Se abren por etapa, se compran, suben de nivel,
## cambian de precio, cobran por minuto y se guardan.


func before_test() -> void:
	Economy.start()
	Trips.start()
	Progress.restore(Config.get_int_array("career", "stage_levels")[1], 0.0)
	Shops.start()
	# Sin negocios de rivales que hayan quedado de otras pruebas (HU-61).
	RivalShops.start()
	GameState.add_money(BigNumber.from_float(100000.0))


func after_test() -> void:
	Shops.start()
	Progress.start()
	Trips.start()
	Economy.start()


func test_shops_open_by_stage() -> void:
	Progress.start()
	assert_bool(Shops.is_unlocked("fruit")).is_false()
	assert_bool(Shops.buy("fruit")).is_false()
	Progress.restore(Config.get_int_array("career", "stage_levels")[1], 0.0)
	assert_bool(Shops.buy("fruit")).is_true()
	assert_int(Shops.level("fruit")).is_equal(1)
	assert_bool(Shops.buy("fruit")).is_false()


func test_upgrade_costs_money_and_raises_income() -> void:
	Shops.buy("fruit")
	var income: float = Shops.income_per_minute("fruit")
	var money: float = GameState.money.to_float()
	var cost: float = Shops.upgrade_cost("fruit")
	assert_bool(Shops.upgrade("fruit")).is_true()
	assert_float(GameState.money.to_float()).is_equal_approx(money - cost, 0.01)
	assert_float(Shops.income_per_minute("fruit")).is_equal_approx(income * 2.0, 0.01)
	assert_float(Shops.upgrade_cost("fruit")).is_greater(cost)


func test_shops_pay_and_price_moves_reputation() -> void:
	Shops.buy("fruit")
	assert_bool(Shops.set_price("fruit", ShopRules.Price.LOW)).is_true()
	assert_bool(Shops.set_price("flowers", ShopRules.Price.LOW)).is_false()
	var money: float = GameState.money.to_float()
	var reputation: int = GameState.reputation
	var pay_every: float = Config.get_float("businesses", "pay_every_s")
	var expected: float = ShopStaff.ledger("fruit", pay_every).net()
	assert_float(expected).is_less(Shops.income_per_minute("fruit") * pay_every / 60.0)
	Shops.advance(pay_every)
	assert_float(GameState.money.to_float() - money).is_equal_approx(expected, 0.01)
	assert_int(GameState.reputation).is_equal(reputation + 1)


func test_restore_keeps_valid_shops_only() -> void:
	Shops.restore({"fruit": {"level": 4, "price": 2}}, 10.0)
	assert_int(Shops.level("fruit")).is_equal(4)
	assert_int(Shops.price("fruit")).is_equal(ShopRules.Price.HIGH)
	Shops.restore({"fruit": {"level": 4, "price": 9}}, 10.0)
	assert_int(Shops.level("fruit")).is_equal(0)


func test_city_shops_open_later_and_help_the_company() -> void:
	var levels: Array[int] = Config.get_int_array("career", "stage_levels")
	assert_bool(Shops.is_unlocked("mechanic")).is_false()
	Progress.restore(levels[2], 0.0)
	assert_bool(Shops.is_unlocked("mechanic")).is_true()
	assert_bool(Shops.is_unlocked("restaurant")).is_false()
	Progress.restore(levels[3], 0.0)
	assert_bool(Shops.is_unlocked("restaurant")).is_true()
	GameState.wear = 0.5
	var repair: float = Garage.repair_cost().to_float()
	# Con taller propio se acaba el descuento del primo Toño (HU-41).
	var tono: float = Family.repair_discount()
	var fuel: float = Fleet.driver_settings()["fuel_cost_per_block"]
	assert_bool(Shops.buy("mechanic")).is_true()
	assert_bool(Shops.buy("gas")).is_true()
	assert_float(Shops.effect("repair")).is_equal(0.25)
	assert_float(Garage.repair_cost().to_float()).is_equal_approx(
		repair * 0.75 / (1.0 - tono), 0.01
	)
	assert_float(Fleet.driver_settings()["fuel_cost_per_block"]).is_equal_approx(fuel * 0.8, 0.0001)
	assert_float(Shops.effect("nada")).is_equal(0.0)
	GameState.wear = 0.0


func test_employees_raise_income_and_costs() -> void:
	Shops.buy("fruit")
	var day: float = Housing.day_seconds()
	var alone: ShopLedger = ShopStaff.ledger("fruit", day)
	assert_float(alone.staff).is_equal(0.0)
	assert_bool(ShopStaff.fire_employee("fruit")).is_false()
	assert_bool(ShopStaff.hire_employee("fruit")).is_true()
	var helped: ShopLedger = ShopStaff.ledger("fruit", day)
	assert_float(helped.income).is_greater(alone.income)
	assert_float(helped.staff).is_greater(0.0)
	for i: int in Shops.rules().max_employees:
		ShopStaff.hire_employee("fruit")
	assert_int(ShopStaff.employees("fruit")).is_equal(Shops.rules().max_employees)
	assert_bool(ShopStaff.can_hire_employee("fruit")).is_false()
	assert_bool(ShopStaff.fire_employee("fruit")).is_true()
	assert_bool(ShopStaff.can_hire_employee("flowers")).is_false()


func test_manager_salary_counts_in_the_books() -> void:
	GameState.add_money(BigNumber.from_float(100000.0))
	Shops.buy("fruit")
	assert_bool(ShopStaff.hire_manager("fruit", "kevin")).is_true()
	var books: ShopLedger = ShopStaff.ledger("fruit", 3600.0)
	assert_float(books.manager).is_equal_approx(
		Shops.catalog.find_manager("kevin").salary_per_hour, 0.01
	)
	Shops.restore(GameState.shops.duplicate(true), 0.0)
	assert_str(ShopStaff.manager_of("fruit")).is_equal("kevin")


func test_big_businesses_open_late_and_help_the_empire() -> void:
	var levels: Array[int] = Config.get_int_array("career", "stage_levels")
	Progress.restore(levels[3], 0.0)
	assert_bool(Shops.is_unlocked("logistics")).is_true()
	assert_bool(Shops.is_unlocked("tech")).is_false()
	Progress.restore(levels[4], 0.0)
	assert_bool(Shops.is_unlocked("tech")).is_true()
	GameState.add_money(BigNumber.from_float(1e7))
	var efficiency: float = Fleet.driver_settings()["efficiency"]
	assert_bool(Shops.buy("logistics")).is_true()
	assert_float(Shops.effect("orders")).is_equal_approx(0.15, 0.0001)
	assert_float(Fleet.driver_settings()["efficiency"]).is_greater(efficiency)
	assert_bool(Shops.buy("radio")).is_true()
	assert_bool(Shops.set_price("radio", ShopRules.Price.HIGH)).is_true()
	var reputation: int = GameState.reputation
	Shops.advance(Config.get_float("businesses", "pay_every_s"))
	# Precio alto baja la reputación, pero la radio propia la compensa.
	assert_int(GameState.reputation).is_greater_equal(reputation)


func test_own_newsroom_tells_good_news() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 51
	News.start()
	News.set_rng(rng)
	GameState.add_money(BigNumber.from_float(1e7))
	Progress.restore(Config.get_int_array("career", "stage_levels")[3], 0.0)
	assert_bool(Shops.buy("newsroom")).is_true()
	var own: Array[String] = []
	for key: Variant in Config.get_section("news")["own_fillers"]:
		own.append(tr(str(key)).replace("{name}", GameState.player_name))
	var seen: int = 0
	for i: int in 40:
		var text: String = News.next_text()
		if own.has(text):
			seen += 1
	assert_int(seen).is_greater(0)
	News.start()
