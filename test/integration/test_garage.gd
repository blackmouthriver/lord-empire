extends GdUnitTestSuite
## Integración: desgaste, avería y reparación del taxi (HU-07) con Garage y Trips.

const START: float = 40000.0

var _clock: FakeClock
var _broke: int = 0
var _failed: int = 0


func before_test() -> void:
	Orders.set_process(false)
	Driving.set_process(false)
	_clock = FakeClock.new(START)
	Services.set_clock(_clock)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 5
	Orders.start(rng)
	Driving.place_taxi(World.taxi_start_node)
	Economy.start()
	Trips.start()
	Garage.start()
	_broke = 0
	_failed = 0
	EventBus.taxi_broke_down.connect(_on_broke)
	EventBus.trip_failed.connect(_on_failed)


func after_test() -> void:
	EventBus.taxi_broke_down.disconnect(_on_broke)
	EventBus.trip_failed.disconnect(_on_failed)
	Services.set_clock(SystemClock.new())
	Garage.set_rng(RandomNumberGenerator.new())
	Orders.start(RandomNumberGenerator.new())
	Economy.start()
	Trips.start()
	Garage.start()
	Orders.set_process(true)
	Driving.set_process(true)


func _on_broke() -> void:
	_broke += 1


func _on_failed(_trip: Trip) -> void:
	_failed += 1


## Pone un pedido cerca del taxi y lo acepta.
func _accept_nearby_order() -> Order:
	_clock.advance(Config.get_float("orders", "spawn_interval_s"))
	Orders.update(_clock.now_unix())
	var order: Order = GameState.order_board.visible_orders()[0]
	assert_bool(Trips.accept(order.id)).is_true()
	return order


## Lleva el taxi al punto del viaje en curso sin animación.
func _arrive(node_id: int) -> void:
	Driving.place_taxi(node_id)
	EventBus.taxi_arrived.emit(node_id)
	# En el origen hay que tocar "Recoger" (HU-59).
	Trips.pick_up_passenger()


func test_finished_trip_adds_wear() -> void:
	var order: Order = _accept_nearby_order()
	_arrive(order.origin)
	_arrive(order.destination)
	assert_float(GameState.wear).is_equal_approx(Garage.current_spec().wear_per_trip, 0.0001)


func test_worn_taxi_breaks_down_mid_ride() -> void:
	var always: RandomNumberGenerator = RandomNumberGenerator.new()
	always.seed = 1
	Garage.restore("compact", false, 0.0, 0.95, false)
	Garage.set_rng(always)
	# Con la probabilidad al 100 % la avería es segura.
	var chance: float = Config.get_float("wear", "breakdown_chance")
	Config.get_section("wear")["breakdown_chance"] = 1.0
	var order: Order = _accept_nearby_order()
	_arrive(order.origin)
	Config.get_section("wear")["breakdown_chance"] = chance
	assert_int(_broke).is_equal(1)
	assert_int(_failed).is_equal(1)
	assert_bool(GameState.broken).is_true()
	assert_object(GameState.active_trip).is_null()
	assert_bool(Driving.request_drive_to(order.destination)).is_false()


func test_broken_taxi_cannot_accept_orders() -> void:
	Garage.restore("compact", false, 0.0, 0.9, true)
	_clock.advance(Config.get_float("orders", "spawn_interval_s"))
	Orders.update(_clock.now_unix())
	var order: Order = GameState.order_board.visible_orders()[0]
	assert_bool(Trips.accept(order.id)).is_false()


func test_repair_costs_money_and_resets_wear() -> void:
	Garage.restore("compact", false, 0.0, 0.5, false)
	GameState.money = BigNumber.from_float(1000.0)
	var cost: float = Garage.repair_cost().to_float()
	# El primo Toño (HU-41) repara más barato mientras no haya taller propio.
	var full_cost: float = (
		Config.get_float("wear", "repair_cost") * (1.0 - Family.repair_discount())
	)
	assert_float(cost).is_equal(ceilf(0.5 * full_cost))
	assert_bool(Garage.repair()).is_true()
	assert_float(GameState.wear).is_equal(0.0)
	assert_float(GameState.money.to_float()).is_equal_approx(1000.0 - cost, 0.001)


func test_repair_needs_money() -> void:
	Garage.restore("compact", false, 0.0, 0.5, false)
	GameState.money = BigNumber.from_float(1.0)
	assert_bool(Garage.repair()).is_false()
	assert_bool(Garage.emergency_repair()).is_false()


func test_emergency_repair_when_broken_and_broke() -> void:
	Garage.restore("compact", false, 0.0, 0.9, true)
	GameState.money = BigNumber.from_float(0.0)
	assert_bool(Garage.needs_emergency_repair()).is_true()
	assert_bool(Garage.emergency_repair()).is_true()
	assert_bool(GameState.broken).is_false()
	assert_float(GameState.wear).is_equal(Config.get_float("wear", "risk_threshold"))
	assert_bool(Garage.is_risky()).is_false()
