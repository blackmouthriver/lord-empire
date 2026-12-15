extends Node
## Gestor de los rivales (HU-23): los taxis de Grupo Salgado que toman pedidos del mismo
## tablero que el jugador y el marcador de viajes del día.
##
## Flujo: Simulation (sim_ticked) -> advance() -> DriverAgent -> EventBus -> escenas.
## Los rivales solo existen con el juego abierto: las ganancias offline no los incluyen.

## Nombre del rival en la carrera por los pasajeros (HU-47).
const COMPANY: String = "rival"

## Rutas ya calculadas, compartidas por todos los taxis del rival.
var _routes: RouteCache = null
var _personality: RivalPersonality = null


func _ready() -> void:
	_personality = load_personality()
	if _personality == null:
		push_error("La personalidad del rival en config/balance.json no es válida.")
	EventBus.sim_ticked.connect(advance)
	# Con lluvia u hora pico cambian los pesos: las rutas guardadas ya no sirven.
	EventBus.weather_changed.connect(func(_rain: bool, _rush: bool) -> void: _routes.clear())
	EventBus.trip_completed.connect(func(_trip: Trip, _on_time: bool) -> void: _player_trip())
	EventBus.driver_delivered.connect(
		func(_amount: BigNumber, _at: Vector2) -> void: _player_trip()
	)
	start()


## Personalidad del rival de esta ciudad según [rival.personality]; null si no es válida.
static func load_personality() -> RivalPersonality:
	var section: Dictionary = Config.get_section("rival")
	var id: Variant = section.get("personality")
	var all: Variant = section.get("personalities")
	if not id is String or not all is Dictionary:
		return null
	var personalities: Dictionary = all
	var data: Variant = personalities.get(id)
	return RivalPersonality.from_dict(id, data) if data is Dictionary else null


## Partida nueva: sin taxis del rival en la calle y marcador en cero.
func start() -> void:
	GameState.rival_taxis.clear()
	GameState.rival_score = RivalScore.new(Housing.day_seconds())
	_routes = RouteCache.new(World.city_graph)


## Carga el marcador de una partida guardada (lo usa SaveGame). Los taxis vuelven a su base.
func restore(elapsed_s: float, player_trips: int, rival_trips: int) -> void:
	start()
	GameState.rival_score.restore(elapsed_s, player_trips, rival_trips)


## Personalidad del rival (agresivo, conservador...).
func personality() -> RivalPersonality:
	return _personality


## true si el rival ya está en la calle: el jugador eligió nombre, vio el prólogo y tiene taxi.
func is_active() -> bool:
	return (
		_personality != null
		and Profile.has_name()
		and GameState.prologue_seen
		and not GameState.car_id.is_empty()
	)


## Taxis que debería tener el rival en la etapa actual del jugador.
func wanted_taxis() -> int:
	return RivalRules.taxis_for_stage(
		Progress.stage(), Config.get_int_array("rival", "taxis_by_stage")
	)


## Cuántos taxis del rival hay en la calle.
func taxi_count() -> int:
	return GameState.rival_taxis.size()


## Posición del taxi index del rival en el mapa.
func taxi_position(index: int) -> Vector2:
	if index < 0 or index >= taxi_count():
		return _node_position(_base_node())
	var taxi: RivalTaxi = GameState.rival_taxis[index]
	if taxi.agent.job == null or taxi.walker == null:
		return taxi.rest_position
	return taxi.walker.position_at(taxi.agent.job.driven_seconds() / _seconds_per_unit())


## Viajes de hoy de la empresa del jugador (él y sus conductores).
func player_trips_today() -> int:
	return GameState.rival_score.player_trips


## Viajes de hoy del rival.
func rival_trips_today() -> int:
	return GameState.rival_score.rival_trips


## Quién va ganando el día.
func leader() -> RivalScore.Leader:
	return GameState.rival_score.leader()


## Avanza seconds de juego: ajusta los taxis a la etapa del jugador y los hace trabajar en el
## tablero board (por omisión el del juego).
func advance(seconds: float, board: OrderBoard = null) -> void:
	if not is_active():
		return
	if GameState.rival_score.advance(seconds):
		_emit_score()
	_sync_taxis()
	var orders: OrderBoard = board if board != null else GameState.order_board
	for taxi: RivalTaxi in GameState.rival_taxis:
		taxi.agent.advance(seconds, orders, World.city_graph)


func _sync_taxis() -> void:
	var wanted: int = wanted_taxis()
	if wanted == taxi_count():
		return
	while taxi_count() < wanted:
		_add_taxi()
	while taxi_count() > wanted:
		GameState.rival_taxis.pop_back()
	EventBus.rival_taxis_changed.emit(taxi_count())


func _add_taxi() -> void:
	var fuel_cost: float = (
		Config.get_float("fuel", "per_unit") * Config.get_float("fuel", "price_per_liter")
	)
	var settings: Dictionary = _personality.agent_settings(_seconds_per_unit(), fuel_cost)
	var agent: DriverAgent = DriverAgent.new(_base_node(), settings)
	agent.router = _routes.find
	agent.order_filter = _wants
	agent.race_mode = true
	agent.company = COMPANY
	# Cada taxi nuevo espera un poco distinto para que no decidan todos a la vez.
	agent.decide_in = _personality.decision_s * (taxi_count() + 1)
	var taxi: RivalTaxi = RivalTaxi.new(agent)
	taxi.rest_position = _node_position(_base_node())
	agent.took_order.connect(_on_took_order.bind(taxi))
	agent.delivered.connect(_on_delivered.bind(taxi))
	agent.picked_up.connect(
		func(order: Order, contested: bool) -> void:
			EventBus.order_taken.emit(order, COMPANY, contested)
	)
	agent.lost_race.connect(_on_lost_race.bind(taxi))
	GameState.rival_taxis.append(taxi)


func _wants(order: Order) -> bool:
	var min_age: float = Config.get_float("rival", "min_order_age_s")
	return _personality.wants(order, Services.clock.now_unix(), min_age)


func _on_took_order(order: Order, path: Array[int], taxi: RivalTaxi) -> void:
	taxi.walker = MapPaths.build_walker(World.city_graph, World.city_layout, path)
	EventBus.rival_took_order.emit(order)


## El jugador o su flotilla llegaron primero (HU-47): el taxi queda libre en esa esquina.
func _on_lost_race(order: Order, taxi: RivalTaxi) -> void:
	taxi.walker = null
	taxi.rest_position = _node_position(order.origin)


func _on_delivered(_net: float, taxi: RivalTaxi) -> void:
	if taxi.walker != null:
		taxi.rest_position = taxi.walker.position_at(taxi.walker.total_cost())
		EventBus.rival_delivered.emit(taxi.rest_position)
	GameState.rival_score.add_rival_trip()
	_emit_score()


func _player_trip() -> void:
	GameState.rival_score.add_player_trip()
	_emit_score()


func _emit_score() -> void:
	EventBus.rival_score_changed.emit(player_trips_today(), rival_trips_today())


func _base_node() -> int:
	return int(Config.get_float("rival", "base_node"))


func _seconds_per_unit() -> float:
	return Config.get_float("taxi", "seconds_per_unit")


func _node_position(node_id: int) -> Vector2:
	return MapPaths.node_position(World.city_graph, World.city_layout, node_id)
