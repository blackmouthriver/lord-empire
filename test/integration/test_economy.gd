extends GdUnitTestSuite
## Integración: gasolina que se gasta al manejar, gasolinera, quedarse varado y grúa.

const START: float = 20000.0

var _clock: FakeClock
var _failed: Array[Trip] = []


func before_test() -> void:
	Orders.set_process(false)
	Driving.set_process(false)
	_clock = FakeClock.new(START)
	Services.set_clock(_clock)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 404
	Orders.start(rng)
	Economy.start()
	Driving.place_taxi(World.taxi_start_node)
	Trips.start()
	_failed.clear()
	EventBus.trip_failed.connect(_on_failed)


func after_test() -> void:
	EventBus.trip_failed.disconnect(_on_failed)
	Services.set_clock(SystemClock.new())
	Orders.start(RandomNumberGenerator.new())
	Economy.start()
	Driving.place_taxi(World.taxi_start_node)
	Trips.start()
	Orders.set_process(true)
	Driving.set_process(true)


func test_new_game_starts_with_money_and_full_tank() -> void:
	assert_float(GameState.money.to_float()).is_equal(Config.get_float("economy", "start_money"))
	assert_float(GameState.fuel).is_equal(Config.get_float("fuel", "tank_liters"))


func test_driving_one_block_uses_fuel_per_unit() -> void:
	var start: int = World.taxi_start_node
	var target: int = World.city_graph.neighbors(start)[0]
	Driving.request_drive_to(target)
	_drive_until_stopped()
	var street: Street = World.city_graph.street_between(start, target)
	var blocks: float = World.city_layout.blocks(street.length())
	var expected: float = (
		Config.get_float("fuel", "tank_liters") - Config.get_float("fuel", "per_unit") * blocks
	)
	assert_float(GameState.fuel).is_equal_approx(expected, 0.0001)


func test_refill_at_gas_station_charges_missing_liters() -> void:
	var station: int = World.gas_stations[0]
	Driving.place_taxi(station)
	GameState.fuel = 2.0
	var price: float = Config.get_float("fuel", "price_per_liter")
	var missing: float = Config.get_float("fuel", "tank_liters") - 2.0
	var money_before: float = GameState.money.to_float()
	assert_bool(Economy.refill()).is_true()
	assert_float(GameState.fuel).is_equal(Config.get_float("fuel", "tank_liters"))
	assert_float(GameState.money.to_float()).is_equal_approx(money_before - missing * price, 0.001)


func test_cannot_refill_away_from_gas_station() -> void:
	GameState.fuel = 1.0
	assert_bool(Economy.is_at_gas_station()).is_false()
	assert_bool(Economy.refill()).is_false()


func test_cannot_refill_without_money_and_money_never_negative() -> void:
	Driving.place_taxi(World.gas_stations[0])
	GameState.fuel = 0.5
	GameState.money = BigNumber.from_float(1.0)
	assert_bool(Economy.can_refill()).is_false()
	assert_bool(Economy.refill()).is_false()
	assert_float(GameState.money.to_float()).is_equal(1.0)
	assert_float(GameState.fuel).is_equal(0.5)


func test_running_out_of_fuel_stops_taxi_and_loses_trip() -> void:
	_clock.advance(Config.get_float("orders", "spawn_interval_s"))
	var order: Order = GameState.order_board.try_spawn(_clock.now_unix())
	Trips.accept(order.id)
	GameState.fuel = 0.05
	_drive_until_stopped()
	assert_bool(GameState.stranded).is_true()
	assert_float(GameState.fuel).is_equal(0.0)
	assert_bool(Driving.is_driving()).is_false()
	assert_bool(Trips.has_active_trip()).is_false()
	assert_int(_failed.size()).is_equal(1)
	assert_bool(Driving.request_drive_to(World.taxi_start_node)).is_false()


func test_paid_tow_takes_taxi_to_a_gas_station() -> void:
	_strand()
	GameState.money = BigNumber.from_float(100.0)
	assert_int(Economy.tow_option()).is_equal(FuelRules.TowOption.PAID)
	assert_bool(Economy.request_tow()).is_true()
	assert_float(GameState.money.to_float()).is_equal_approx(
		100.0 - Config.get_float("fuel", "tow_cost"), 0.001
	)
	assert_bool(GameState.stranded).is_false()
	assert_bool(World.gas_stations.has(GameState.taxi_node)).is_true()
	assert_float(GameState.fuel).is_equal(Config.get_float("fuel", "tow_fuel_liters"))


func test_free_tow_once_per_cooldown_without_money() -> void:
	_strand()
	GameState.money = BigNumber.zero()
	assert_int(Economy.tow_option()).is_equal(FuelRules.TowOption.FREE)
	assert_bool(Economy.request_tow()).is_true()
	assert_float(GameState.money.to_float()).is_equal(0.0)
	_strand()
	assert_int(Economy.tow_option()).is_equal(FuelRules.TowOption.UNAVAILABLE)
	assert_bool(Economy.request_tow()).is_false()
	_clock.advance(Config.get_float("fuel", "free_tow_cooldown_h") * 3600.0)
	assert_int(Economy.tow_option()).is_equal(FuelRules.TowOption.FREE)
	assert_bool(Economy.request_tow()).is_true()


func _strand() -> void:
	var start: int = GameState.taxi_node
	Driving.request_drive_to(World.city_graph.neighbors(start)[0])
	GameState.fuel = 0.01
	_drive_until_stopped()


func _drive_until_stopped() -> void:
	for i: int in 3000:
		if not Driving.is_driving():
			return
		Driving.advance(0.05)


func _on_failed(trip: Trip) -> void:
	_failed.append(trip)
