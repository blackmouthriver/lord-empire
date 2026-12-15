extends GdUnitTestSuite
## Integración: el gestor Weather (HU-24) lleva la hora del día, cambia el peso de las calles
## con lluvia y hora pico, cambia los pedidos con lluvia, avisa antes de llover y se guarda.

var _warnings: int = 0
var _changes: Array[bool] = []


func before_test() -> void:
	Orders.set_process(false)
	Simulation.set_process(false)
	Profile.restore_name("Mateo Rivas")
	_warnings = 0
	_changes.clear()
	EventBus.rain_warning.connect(_on_warning)
	EventBus.weather_changed.connect(_on_changed)


func after_test() -> void:
	EventBus.rain_warning.disconnect(_on_warning)
	EventBus.weather_changed.disconnect(_on_changed)
	GameState.player_name = ""
	Weather.start()
	Orders.set_process(true)
	Simulation.set_process(true)


func _on_warning() -> void:
	_warnings += 1


func _on_changed(raining: bool, _rush: bool) -> void:
	_changes.append(raining)


func _hour_s() -> float:
	return Weather.day_seconds() / WeatherRules.HOURS_PER_DAY


## Primer día (desde el 1) con lluvia según la config.
func _rainy_day() -> int:
	for day: int in range(1, 60):
		if WeatherState.rain_for_day(day, Weather.rules()) != Vector2.ZERO:
			return day
	return -1


func _avenue_and_street() -> Array[Vector2i]:
	var rules: WeatherRules = Weather.rules()
	var column: int = rules.avenue_columns[0]
	var row: int = 1 if rules.avenue_rows[0] != 1 else 2
	return [Vector2i(column, row), Vector2i(column, row + 1)]


func test_new_game_starts_at_the_start_hour() -> void:
	Weather.start()
	var hour: float = Config.get_float("weather", "start_hour")
	assert_float(Weather.state().hour).is_equal_approx(hour, 0.001)
	assert_str(Weather.clock_text()).is_equal("%02d:00" % int(hour))


func test_time_only_runs_with_a_started_game() -> void:
	Weather.restore(100.0)
	GameState.player_name = ""
	Weather.advance(50.0)
	assert_float(GameState.game_time_s).is_equal(100.0)
	Profile.restore_name("Mateo Rivas")
	Weather.advance(50.0)
	assert_float(GameState.game_time_s).is_equal(150.0)


func test_rush_hour_slows_only_avenues() -> void:
	var rules: WeatherRules = Weather.rules()
	var cells: Array[Vector2i] = _avenue_and_street()
	var from_id: int = World.city_graph.node_at(cells[0])
	var to_id: int = World.city_graph.node_at(cells[1])
	var base: float = World.city_graph.base_weight(from_id, to_id)
	# Busca una hora pico de un día sin lluvia.
	for day: int in range(1, 60):
		if WeatherState.rain_for_day(day, rules) == Vector2.ZERO:
			Weather.restore(day * Weather.day_seconds() + (rules.rush_hours[0].x + 0.5) * _hour_s())
			break
	assert_bool(Weather.state().rush).is_true()
	var expected: float = base * rules.rush_factor
	assert_float(World.city_graph.edge_weight(from_id, to_id)).is_equal_approx(expected, 0.001)
	Weather.start()


func test_rain_warns_then_slows_streets_and_pays_more() -> void:
	var rules: WeatherRules = Weather.rules()
	var day: int = _rainy_day()
	var rain: Vector2 = WeatherState.rain_for_day(day, rules)
	var day_start: float = day * Weather.day_seconds()
	Weather.restore(day_start + (rain.x - rules.rain_warning_hours - 0.1) * _hour_s())
	Weather.advance(0.2 * _hour_s())
	assert_int(_warnings).is_equal(1)
	Weather.advance(rules.rain_warning_hours * _hour_s())
	assert_bool(Weather.state().raining).is_true()
	assert_bool(_changes.has(true)).is_true()
	assert_float(World.city_graph.edge_weight(0, 1)).is_greater(World.city_graph.base_weight(0, 1))
	# Un tablero nuevo hereda las condiciones de lluvia.
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 9
	Orders.start(rng)
	var spawn_s: float = Config.get_float("orders", "spawn_interval_s")
	var order: Order = GameState.order_board.try_spawn(Services.clock.now_unix() + spawn_s)
	var plain: float = (
		OrderRules.from_dict(Config.get_section("orders")).pay_for(order.distance).to_float()
	)
	assert_float(order.pay.to_float()).is_equal(roundf(plain * rules.rain_pay_factor))
	Weather.start()
	Orders.start(RandomNumberGenerator.new())
	assert_float(World.city_graph.edge_weight(0, 1)).is_equal(World.city_graph.base_weight(0, 1))


func test_game_time_is_saved_and_loaded() -> void:
	SaveGame.set_storage(MemorySaveStorage.new())
	Weather.restore(777.0)
	assert_bool(SaveGame.save_game()).is_true()
	Weather.start()
	SaveGame.load_game()
	SaveGame.set_storage(FileSaveStorage.new())
	assert_float(GameState.game_time_s).is_equal_approx(777.0, 0.001)
