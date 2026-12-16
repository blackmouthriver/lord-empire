extends GdUnitTestSuite
## Integración: vender o delegar la ciudad ganada (HU-62) con Prestige y los gestores de la
## ciudad.

const RICH: float = 100000.0

var _left: Array = []


func before_test() -> void:
	Orders.set_process(false)
	Driving.set_process(false)
	Simulation.set_process(false)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 62
	Prestige.set_rng(rng)
	Prestige.start()
	Progress.restore(30, 0.0)
	Rewards.restore(-1, 0, 40)
	GameState.money = BigNumber.from_float(RICH)
	GameState.fleet_cars = 2
	Hegemony.start()
	GameState.city_won = true
	_left.clear()
	EventBus.city_left.connect(_on_left)


func after_test() -> void:
	EventBus.city_left.disconnect(_on_left)
	InfluenceBonuses.start()
	Prestige.start()
	Prestige._reset_city()
	Progress.start()
	Rewards.start()
	Orders.set_process(true)
	Driving.set_process(true)
	Simulation.set_process(true)


func _on_left(sold: bool, gained: int) -> void:
	_left.append([sold, gained])


func test_cannot_leave_before_winning_the_city() -> void:
	GameState.city_won = false
	assert_bool(Prestige.can_leave()).is_false()
	assert_bool(Prestige.sell()).is_false()
	assert_bool(Prestige.delegate()).is_false()
	assert_int(GameState.influence).is_equal(0)


func test_selling_gives_influence_and_restarts_the_city() -> void:
	var offer: int = Prestige.sale_offer()
	assert_int(offer).is_greater(0)
	assert_bool(Prestige.sell()).is_true()
	assert_int(GameState.influence).is_equal(offer)
	assert_int(GameState.cities_sold).is_equal(1)
	assert_float(GameState.money.to_float()).is_equal(Config.get_float("economy", "start_money"))
	assert_int(GameState.fleet_cars).is_equal(0)
	assert_bool(GameState.city_won).is_false()
	assert_bool(GameState.car_owned).is_false()
	assert_array(_left).is_equal([[true, offer]])


func test_selling_keeps_what_is_personal() -> void:
	Prestige.sell()
	assert_int(GameState.level).is_equal(30)
	assert_int(GameState.gold_bars).is_equal(40)


func test_delegating_gives_less_influence_and_income() -> void:
	var sale: int = Prestige.sale_offer()
	var offer: int = Prestige.delegate_offer()
	var income: float = Prestige.delegate_income_offer()
	assert_int(offer).is_less(sale)
	assert_bool(Prestige.delegate()).is_true()
	assert_int(GameState.influence).is_equal(offer)
	assert_int(GameState.cities_delegated).is_equal(1)
	assert_float(GameState.delegated_income).is_equal_approx(income, 0.001)
	var before: float = GameState.money.to_float()
	Prestige.advance(60.0)
	assert_float(GameState.money.to_float()).is_equal_approx(before + income, 0.01)


func test_company_value_counts_money_and_fleet() -> void:
	var rules: PrestigeRules = Prestige.rules()
	assert_float(Prestige.company_value()).is_greater_equal(RICH + 2.0 * rules.car_value)


func test_start_money_bonus_survives_selling() -> void:
	GameState.prestige_bonuses = {"start": 2}
	assert_bool(Prestige.sell()).is_true()
	var expected: float = Config.get_float("economy", "start_money") + 2000.0
	assert_float(GameState.money.to_float()).is_equal(expected)
	assert_dict(GameState.prestige_bonuses).is_equal({"start": 2})
