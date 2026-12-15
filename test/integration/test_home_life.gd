extends GdUnitTestSuite
## Integración (HU-57): el barrio de la vivienda, la cercanía a la sede, la oficina en casa y
## una casa descuidada tienen efectos; la bolsa sigue cerrada.


func before_test() -> void:
	Housing.start()
	Zones.start()
	Fleet.start()
	Trips.start()
	Economy.start()
	GameState.add_money(BigNumber.from_float(1e6))


func after_test() -> void:
	Housing.start()
	Zones.start()
	Trips.start()
	Economy.start()
	GameState.city_won = false


func _home_district() -> int:
	var node: int = Housing.current_home().node
	return World.district_map.index_at(World.city_graph.node_grid_position(node))


func test_own_district_raises_reputation_each_day() -> void:
	Zones.board().add_player(_home_district())
	var reputation: int = GameState.reputation
	EventBus.city_day_ended.emit()
	assert_int(GameState.reputation).is_equal(reputation + 1)


func test_rival_district_lowers_reputation_each_day() -> void:
	Zones.board().add_rival(_home_district(), 0)
	var reputation: int = GameState.reputation
	EventBus.city_day_ended.emit()
	assert_int(GameState.reputation).is_equal(reputation - 1)


func test_neglected_home_costs_experience() -> void:
	assert_float(HomeLife.xp_penalty()).is_equal(0.0)
	GameState.home_rent_debt = 10.0
	assert_float(HomeLife.xp_penalty()).is_greater(0.0)
	assert_bool(HomeLife.effects().neglected).is_true()


func test_home_office_and_hq_help_the_fleet() -> void:
	var before: float = HomeLife.fleet_bonus()
	var near: float = HomeLife.effects().fleet_bonus()
	assert_float(before).is_equal(near)
	GameState.home_upgrades = {"bed": 1, "workshop": 1}
	assert_bool(Housing.buy_upgrade("office")).is_true()
	assert_float(HomeLife.fleet_bonus()).is_greater(before)


func test_stock_market_stays_locked() -> void:
	assert_bool(HomeLife.stocks_locked()).is_true()
	GameState.city_won = true
	# Una ciudad no alcanza: hacen falta dos.
	assert_bool(HomeLife.stocks_locked()).is_true()
