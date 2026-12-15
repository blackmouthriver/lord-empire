extends GdUnitTestSuite
## Pruebas de SaveSanity: rangos, lugares del mapa y crecimiento del dinero.


func _limits() -> SaveLimits:
	var graph: CityGraph = (
		CityGraph
		. from_dict(
			{
				"nodes": [{"id": 0, "x": 0, "y": 0}, {"id": 1, "x": 1, "y": 0}],
				"edges": [{"from": 0, "to": 1, "weight": 1.0}],
			}
		)
	)
	var limits: SaveLimits = SaveLimits.new(graph, 6.0)
	limits.reputation_min = 0
	limits.reputation_max = 100
	limits.name_min_length = 2
	limits.name_max_length = 20
	limits.max_money_growth = 1000.0
	limits.money_growth_floor = 1000.0
	limits.max_cars = 2
	return limits


func _snapshot(money: float = 50.0) -> GameSnapshot:
	var shot: GameSnapshot = GameSnapshot.new()
	shot.money = BigNumber.from_float(money)
	shot.player_name = "Mateo Rivas"
	shot.taxi_node = 1
	shot.reputation = 50
	shot.fuel = 6.0
	return shot


func test_normal_snapshot_is_plausible() -> void:
	assert_bool(SaveSanity.is_plausible(_snapshot(), _limits())).is_true()
	var unnamed: GameSnapshot = _snapshot()
	unnamed.player_name = ""
	assert_bool(SaveSanity.is_plausible(unnamed, _limits())).is_true()


func test_out_of_range_values_are_rejected() -> void:
	var cases: Array[Callable] = [
		func(s: GameSnapshot) -> void: s.money = BigNumber.from_float(-1.0),
		func(s: GameSnapshot) -> void: s.level = 0,
		func(s: GameSnapshot) -> void: s.xp = -5.0,
		func(s: GameSnapshot) -> void: s.fuel = 6.5,
		func(s: GameSnapshot) -> void: s.reputation = 101,
		func(s: GameSnapshot) -> void: s.taxi_node = 99,
		func(s: GameSnapshot) -> void: s.player_name = "<script>",
	]
	for change: Callable in cases:
		var shot: GameSnapshot = _snapshot()
		change.call(shot)
		assert_bool(SaveSanity.is_plausible(shot, _limits())).is_false()


func test_trip_to_unknown_place_is_rejected() -> void:
	var order: Order = Order.new(1, 0, 42, 3)
	order.pay = BigNumber.from_float(10.0)
	order.time_limit_s = 20.0
	var shot: GameSnapshot = _snapshot()
	shot.trip = Trip.new(order, 0.0)
	assert_bool(SaveSanity.is_plausible(shot, _limits())).is_false()
	order.destination = 1
	assert_bool(SaveSanity.is_plausible(shot, _limits())).is_true()


func test_drivers_need_cars_and_known_corners() -> void:
	var shot: GameSnapshot = _snapshot()
	shot.drivers = [DriverRecord.new(0)]
	assert_bool(SaveSanity.is_plausible(shot, _limits())).is_false()
	shot.fleet_cars = 1
	assert_bool(SaveSanity.is_plausible(shot, _limits())).is_true()
	shot.drivers[0].node = 50
	assert_bool(SaveSanity.is_plausible(shot, _limits())).is_false()
	shot.drivers[0].node = 0
	shot.drivers[0].debt = -1.0
	assert_bool(SaveSanity.is_plausible(shot, _limits())).is_false()


func test_fleet_cars_stay_within_the_maximum() -> void:
	var shot: GameSnapshot = _snapshot()
	shot.fleet_cars = 2
	assert_bool(SaveSanity.is_plausible(shot, _limits())).is_true()
	shot.fleet_cars = 3
	assert_bool(SaveSanity.is_plausible(shot, _limits())).is_false()
	shot.fleet_cars = -1
	assert_bool(SaveSanity.is_plausible(shot, _limits())).is_false()


func test_money_jump_against_previous_is_rejected() -> void:
	var previous: GameSnapshot = _snapshot(50.0)
	assert_bool(SaveSanity.is_plausible(_snapshot(900.0), _limits(), previous)).is_true()
	assert_bool(SaveSanity.is_plausible(_snapshot(50000.0), _limits(), previous)).is_true()
	assert_bool(SaveSanity.is_plausible(_snapshot(50001.0), _limits(), previous)).is_false()


func test_money_growth_floor() -> void:
	var limits: SaveLimits = _limits()
	var zero: BigNumber = BigNumber.zero()
	assert_bool(SaveSanity.is_money_growth_ok(zero, BigNumber.from_float(1000.0), limits)).is_true()
	(
		assert_bool(SaveSanity.is_money_growth_ok(zero, BigNumber.from_float(1001.0), limits))
		. is_false()
	)


func test_unknown_or_too_high_upgrades_are_rejected() -> void:
	var limits: SaveLimits = _limits()
	limits.upgrades = UpgradeTree.from_list(
		[
			{
				"id": "engine",
				"name_key": "E",
				"stat": "speed",
				"step": 0.1,
				"max_level": 3,
				"base_cost": 1
			}
		]
	)
	var shot: GameSnapshot = _snapshot()
	shot.taxi_upgrades = {"engine": 3}
	assert_bool(SaveSanity.is_plausible(shot, limits)).is_true()
	shot.taxi_upgrades = {"engine": 4}
	assert_bool(SaveSanity.is_plausible(shot, limits)).is_false()
	shot.taxi_upgrades = {"wings": 1}
	assert_bool(SaveSanity.is_plausible(shot, limits)).is_false()


func test_unknown_home_or_negative_debt_is_rejected() -> void:
	var limits: SaveLimits = _limits()
	limits.homes = HomeCatalog.from_list(
		[{"id": "room", "name_key": "R", "node": 0, "rent_per_day": 40, "buy_cost": 0}]
	)
	var shot: GameSnapshot = _snapshot()
	shot.home_id = "room"
	assert_bool(SaveSanity.is_plausible(shot, limits)).is_true()
	shot.home_id = "castle"
	assert_bool(SaveSanity.is_plausible(shot, limits)).is_false()
	shot.home_id = "room"
	shot.home_rent_debt = -1.0
	assert_bool(SaveSanity.is_plausible(shot, limits)).is_false()
