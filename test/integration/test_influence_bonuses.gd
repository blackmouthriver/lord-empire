extends GdUnitTestSuite
## Integración: bonos permanentes que se compran con Influencia (HU-63).


func before_test() -> void:
	InfluenceBonuses.start()
	Prestige.start()
	Economy.start()
	Fleet.start()


func after_test() -> void:
	InfluenceBonuses.start()
	Prestige.start()
	Economy.start()


func test_buying_spends_influence_not_money() -> void:
	GameState.influence = 100
	var money: float = GameState.money.to_float()
	var cost: int = roundi(InfluenceBonuses.upgrade_cost("fare").to_float())
	assert_bool(InfluenceBonuses.buy_upgrade("fare")).is_true()
	assert_int(GameState.influence).is_equal(100 - cost)
	assert_float(GameState.money.to_float()).is_equal(money)
	assert_int(InfluenceBonuses.upgrade_level("fare")).is_equal(1)


func test_cannot_buy_without_influence() -> void:
	GameState.influence = 0
	assert_bool(InfluenceBonuses.buy_upgrade("fare")).is_false()
	assert_int(InfluenceBonuses.check_upgrade("fare")).is_equal(UpgradeTree.Check.NO_MONEY)


func test_each_level_costs_more() -> void:
	GameState.influence = 1000
	var first: float = InfluenceBonuses.upgrade_cost("staff").to_float()
	InfluenceBonuses.buy_upgrade("staff")
	assert_float(InfluenceBonuses.upgrade_cost("staff").to_float()).is_greater(first)


func test_bonuses_change_fare_wages_offline_and_start() -> void:
	var salary: float = Fleet.salary_per_hour()
	GameState.prestige_bonuses = {"fare": 2, "staff": 5, "offline": 3, "start": 2}
	assert_float(InfluenceBonuses.fare_bonus()).is_equal_approx(0.1, 0.0001)
	assert_float(Fleet.salary_per_hour()).is_equal_approx(salary * 0.8, 0.01)
	assert_float(InfluenceBonuses.offline_extra_hours()).is_equal(3.0)
	assert_float(InfluenceBonuses.start_money()).is_equal(2000.0)


func test_bad_saved_levels_start_from_zero() -> void:
	InfluenceBonuses.restore({"fare": 99})
	assert_dict(GameState.prestige_bonuses).is_empty()
	InfluenceBonuses.restore({"fare": 1})
	assert_int(InfluenceBonuses.upgrade_level("fare")).is_equal(1)


func test_cost_text_is_in_influence() -> void:
	var text: String = InfluenceBonuses.cost_text(BigNumber.from_float(15.0))
	assert_str(text).is_equal(tr("PRESTIGE_BONUS_BUY") % 15)
