extends GdUnitTestSuite
## Integración: el gestor Orders crea y vence pedidos con el reloj falso y avisa por el EventBus.

const START: float = 5000.0

var _clock: FakeClock
var _spawned: Array[Order] = []
var _expired: Array[Order] = []


func before_test() -> void:
	Orders.set_process(false)
	_clock = FakeClock.new(START)
	Services.set_clock(_clock)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 314
	Orders.start(rng)
	_spawned.clear()
	_expired.clear()
	EventBus.order_spawned.connect(_on_spawned)
	EventBus.order_expired.connect(_on_expired)


func after_test() -> void:
	EventBus.order_spawned.disconnect(_on_spawned)
	EventBus.order_expired.disconnect(_on_expired)
	Services.set_clock(SystemClock.new())
	Orders.start(RandomNumberGenerator.new())
	Orders.set_process(true)


func test_order_spawns_every_interval_on_the_real_city() -> void:
	var interval: float = Config.get_float("orders", "spawn_interval_s")
	_clock.advance(interval)
	Orders.update(_clock.now_unix())
	assert_int(_spawned.size()).is_equal(1)
	var order: Order = _spawned[0]
	assert_bool(World.city_graph.has_node(order.origin)).is_true()
	assert_int(order.origin).is_not_equal(order.destination)
	(
		assert_bool(
			Dijkstra.find_route(World.city_graph, order.origin, order.destination).is_found()
		)
		. is_true()
	)
	assert_int(GameState.order_board.visible_count()).is_equal(1)


func test_board_never_exceeds_max_visible() -> void:
	var interval: float = Config.get_float("orders", "spawn_interval_s")
	var max_visible: int = int(Config.get_float("orders", "max_visible"))
	for i: int in max_visible + 3:
		_clock.advance(interval)
		# Sin vencer: se adelanta solo el intervalo y se mira el tope.
		GameState.order_board.try_spawn(_clock.now_unix())
	assert_int(GameState.order_board.visible_count()).is_equal(max_visible)


func test_order_expires_and_is_announced() -> void:
	var interval: float = Config.get_float("orders", "spawn_interval_s")
	var expire_s: float = Config.get_float("orders", "expire_s")
	_clock.advance(interval)
	Orders.update(_clock.now_unix())
	_clock.advance(expire_s)
	Orders.update(_clock.now_unix())
	assert_int(_expired.size()).is_equal(1)
	assert_int(_expired[0].id).is_equal(_spawned[0].id)


func _on_spawned(order: Order) -> void:
	_spawned.append(order)


func _on_expired(order: Order) -> void:
	_expired.append(order)
