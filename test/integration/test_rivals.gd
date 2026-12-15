extends GdUnitTestSuite
## Integración: los taxis de Grupo Salgado (HU-23) y de las otras empresas (HU-55) toman
## pedidos del mismo tablero, respetan el juego limpio, crecen con la etapa del jugador y llevan el marcador del día.

const START: float = 50000.0

var _clock: FakeClock
var _taken: Array[Order] = []


func before_test() -> void:
	Orders.set_process(false)
	Driving.set_process(false)
	Simulation.set_process(false)
	_clock = FakeClock.new(START)
	Services.set_clock(_clock)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 77
	Orders.start(rng)
	Progress.start()
	Garage.restore("own", true, 0.0, 0.0, false)
	Profile.restore_name("Mateo Rivas")
	Story.restore(true)
	Rivals.start()
	_taken.clear()
	EventBus.rival_took_order.connect(_on_taken)


func after_test() -> void:
	EventBus.rival_took_order.disconnect(_on_taken)
	Services.set_clock(SystemClock.new())
	GameState.player_name = ""
	Story.start()
	Garage.start()
	Progress.start()
	Orders.start(RandomNumberGenerator.new())
	Rivals.start()
	Orders.set_process(true)
	Driving.set_process(true)
	Simulation.set_process(true)


func _on_taken(order: Order, _company: int) -> void:
	_taken.append(order)


func _spawn_order() -> void:
	_clock.advance(Config.get_float("orders", "spawn_interval_s"))
	GameState.order_board.try_spawn(_clock.now_unix())


## Avanza el reloj y el rival juntos, en pasos de 1 s.
func _run(seconds: int) -> void:
	for i: int in seconds:
		_clock.advance(1.0)
		Rivals.advance(1.0)


func test_companies_come_from_config() -> void:
	var section: Dictionary = Config.get_section("rival")
	assert_int(Rivals.companies().size()).is_equal((section["companies"] as Array).size())
	assert_str(Rivals.company(0).id).is_equal(Rivals.COMPANY)
	assert_str(Rivals.personality().id).is_equal(section["companies"][0]["personality"])
	assert_object(Rivals.company(99)).is_null()


func test_not_on_the_street_before_the_prologue() -> void:
	Story.start()
	Rivals.advance(1.0)
	assert_bool(Rivals.is_active()).is_false()
	assert_int(Rivals.taxi_count()).is_equal(0)


func test_not_on_the_street_without_a_taxi() -> void:
	Garage.start()
	assert_bool(Rivals.is_active()).is_false()


func test_taxis_follow_the_player_stage() -> void:
	Rivals.advance(0.1)
	assert_int(Rivals.taxi_count()).is_equal(_wanted_total())
	# Al principio solo Salgado está en la calle; las otras empresas llegan después.
	assert_int(Rivals.taxi_count(0)).is_equal(Rivals.wanted_taxis(0))
	assert_int(Rivals.taxi_count(1)).is_equal(0)
	var levels: Array[int] = Config.get_int_array("career", "stage_levels")
	Progress.restore(levels[levels.size() - 1], 0.0)
	Rivals.advance(0.1)
	assert_int(Rivals.taxi_count()).is_equal(_wanted_total())
	for index: int in Rivals.companies().size():
		assert_int(Rivals.taxi_count(index)).is_greater(0)
	# Cada taxi tiene el color de su empresa.
	var last: int = Rivals.taxi_count() - 1
	var owner: RivalCompany = Rivals.company(GameState.rival_taxis[last].company)
	assert_object(Rivals.taxi_color(last)).is_equal(owner.color)
	Progress.start()
	Rivals.advance(0.1)
	assert_int(Rivals.taxi_count()).is_equal(_wanted_total())


func test_each_company_scores_and_the_best_leads() -> void:
	var levels: Array[int] = Config.get_int_array("career", "stage_levels")
	Progress.restore(levels[levels.size() - 1], 0.0)
	Rivals.advance(0.1)
	var taxi: RivalTaxi = GameState.rival_taxis[Rivals.taxi_count() - 1]
	var company: int = taxi.company
	taxi.agent.delivered.emit(10.0)
	taxi.agent.delivered.emit(10.0)
	assert_int(Rivals.rival_trips_today(company)).is_equal(2)
	assert_int(Rivals.rival_trips_today(0)).is_equal(0)
	assert_int(Rivals.rival_trips_today()).is_equal(2)
	assert_int(Rivals.top_company()).is_equal(company)
	assert_int(Rivals.rival_trips_today(99)).is_equal(0)


func _wanted_total() -> int:
	var total: int = 0
	for index: int in Rivals.companies().size():
		total += Rivals.wanted_taxis(index)
	return total


func test_player_sees_new_orders_first() -> void:
	_spawn_order()
	var min_age: int = int(Config.get_float("rival", "min_order_age_s"))
	_run(min_age - 1)
	assert_array(_taken).is_empty()
	assert_int(GameState.order_board.visible_count()).is_equal(1)


func test_rival_takes_an_old_order_and_scores() -> void:
	_spawn_order()
	_run(int(Config.get_float("rival", "min_order_age_s")) + 10)
	assert_int(_taken.size()).is_equal(1)
	# Carrera (HU-47): el pedido queda marcado hasta que el rival recoge al pasajero.
	var order: Order = (
		GameState.order_board.visible_orders()[0]
		if GameState.order_board.visible_count() > 0
		else null
	)
	if order != null:
		assert_bool(GameState.order_board.is_claimed_by(order.id, Rivals.COMPANY)).is_true()
	_run(300)
	assert_int(GameState.order_board.visible_count()).is_equal(0)
	assert_int(Rivals.rival_trips_today()).is_equal(1)
	assert_int(Rivals.leader()).is_equal(RivalScore.Leader.RIVAL)


func test_player_and_driver_trips_count_for_the_player() -> void:
	EventBus.trip_completed.emit(Trip.new(Order.new(1, 0, 1, 1), 0.0), true)
	EventBus.driver_delivered.emit(BigNumber.from_float(10.0), Vector2.ZERO)
	assert_int(Rivals.player_trips_today()).is_equal(2)


func test_score_resets_with_a_new_day() -> void:
	Rivals.restore(Housing.day_seconds() - 1.0, 4, 2)
	Rivals.advance(2.0)
	assert_int(Rivals.player_trips_today()).is_equal(0)
	assert_int(Rivals.rival_trips_today()).is_equal(0)


func test_taxi_position_is_on_the_map() -> void:
	Rivals.advance(0.1)
	var base: int = Rivals.company(0).base_node
	var expected: Vector2 = World.city_layout.grid_to_world(
		World.city_graph.node_grid_position(base)
	)
	assert_vector(Rivals.taxi_position(0)).is_equal(expected)
	assert_vector(Rivals.taxi_position(99)).is_equal(expected)


func test_score_is_saved_and_loaded() -> void:
	SaveGame.set_storage(MemorySaveStorage.new())
	Rivals.restore(120.0, 3, 5)
	assert_bool(SaveGame.save_game()).is_true()
	Rivals.start()
	assert_int(Rivals.rival_trips_today()).is_equal(0)
	SaveGame.load_game()
	SaveGame.set_storage(FileSaveStorage.new())
	assert_int(Rivals.player_trips_today()).is_equal(3)
	assert_int(Rivals.rival_trips_today()).is_equal(5)
	assert_float(GameState.rival_score.elapsed_s).is_equal_approx(120.0, 0.001)
