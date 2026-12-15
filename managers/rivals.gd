extends Node
## Gestor de los rivales (HU-23, HU-55): los taxis de las empresas rivales (Grupo Salgado y las
## que llegan después) que toman pedidos del mismo tablero que el jugador, y el marcador de
## viajes del día.
##
## Flujo: Simulation (sim_ticked) -> advance() -> DriverAgent -> EventBus -> escenas.
## Los rivales solo existen con el juego abierto: las ganancias offline no los incluyen.

## Nombre de Grupo Salgado (la primera empresa rival) en la carrera por los pasajeros (HU-47).
const COMPANY: String = "salgado"

## Rutas ya calculadas, compartidas por todos los taxis rivales.
var _routes: RouteCache = null
var _companies: Array[RivalCompany] = []


func _ready() -> void:
	_companies = RivalCompany.list_from(Config.get_section("rival"))
	if _companies.is_empty():
		push_error("Las empresas rivales de config/balance.json no son válidas.")
	EventBus.sim_ticked.connect(advance)
	# Con lluvia u hora pico cambian los pesos: las rutas guardadas ya no sirven.
	EventBus.weather_changed.connect(func(_rain: bool, _rush: bool) -> void: _routes.clear())
	EventBus.trip_completed.connect(func(_trip: Trip, _on_time: bool) -> void: _player_trip())
	EventBus.driver_delivered.connect(
		func(_amount: BigNumber, _at: Vector2) -> void: _player_trip()
	)
	start()


## Partida nueva: sin taxis rivales en la calle y marcador en cero.
func start() -> void:
	GameState.rival_taxis.clear()
	GameState.rival_score = RivalScore.new(Housing.day_seconds(), company_count())
	_routes = RouteCache.new(World.city_graph)


## Carga el marcador de una partida guardada (lo usa SaveGame). Los taxis vuelven a su base.
func restore(
	elapsed_s: float,
	player_trips: int,
	rival_trips: int,
	company_trips: PackedInt32Array = PackedInt32Array()
) -> void:
	start()
	GameState.rival_score.restore(elapsed_s, player_trips, rival_trips, company_trips)


## Empresas rivales de la ciudad, en el orden de config.
func companies() -> Array[RivalCompany]:
	return _companies


## Cuántas empresas rivales hay.
func company_count() -> int:
	return maxi(_companies.size(), 1)


## Empresa rival index; null si no existe.
func company(index: int) -> RivalCompany:
	return _companies[index] if index >= 0 and index < _companies.size() else null


## Personalidad de Grupo Salgado (agresivo, conservador...).
func personality() -> RivalPersonality:
	return null if _companies.is_empty() else _companies[0].personality


## true si los rivales ya están en la calle: el jugador eligió nombre, vio el prólogo y tiene
## taxi.
func is_active() -> bool:
	return (
		not _companies.is_empty()
		and Profile.has_name()
		and GameState.prologue_seen
		and not GameState.car_id.is_empty()
	)


## Taxis que debería tener la empresa rival index (por omisión Salgado) en la etapa actual.
func wanted_taxis(index: int = 0) -> int:
	var rival: RivalCompany = company(index)
	return 0 if rival == null else rival.taxis_for_stage(Progress.stage())


## Cuántos taxis rivales hay en la calle; con index, solo los de esa empresa.
func taxi_count(index: int = -1) -> int:
	if index < 0:
		return GameState.rival_taxis.size()
	var count: int = 0
	for taxi: RivalTaxi in GameState.rival_taxis:
		if taxi.company == index:
			count += 1
	return count


## Posición del taxi rival index en el mapa.
func taxi_position(index: int) -> Vector2:
	if index < 0 or index >= taxi_count():
		return _node_position(_base_node(0))
	var taxi: RivalTaxi = GameState.rival_taxis[index]
	if taxi.agent.job == null or taxi.walker == null:
		return taxi.rest_position
	return taxi.walker.position_at(taxi.agent.job.driven_seconds() / _seconds_per_unit())


## Color de la empresa del taxi rival index.
func taxi_color(index: int) -> Color:
	var rival: RivalCompany = null
	if index >= 0 and index < taxi_count():
		rival = company(GameState.rival_taxis[index].company)
	return rival.color if rival != null else Color.WHITE


## Viajes de hoy de la empresa del jugador (él y sus conductores).
func player_trips_today() -> int:
	return GameState.rival_score.player_trips


## Viajes de hoy del rival que más lleva; con index, los de esa empresa.
func rival_trips_today(index: int = -1) -> int:
	var score: RivalScore = GameState.rival_score
	if index < 0:
		return score.rival_trips
	return score.company_trips[index] if index < score.company_trips.size() else 0


## Empresa rival que más viajes lleva hoy (la primera si van empatadas).
func top_company() -> int:
	var best: int = 0
	var trips: PackedInt32Array = GameState.rival_score.company_trips
	for index: int in trips.size():
		if trips[index] > trips[best]:
			best = index
	return best


## Quién va ganando el día.
func leader() -> RivalScore.Leader:
	return GameState.rival_score.leader()


## Avanza seconds de juego: ajusta los taxis de cada empresa a la etapa del jugador y los hace
## trabajar en el tablero board (por omisión el del juego).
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
	var changed: bool = false
	for index: int in _companies.size():
		var wanted: int = _wanted_now(index)
		while taxi_count(index) < wanted:
			_add_taxi(index)
			changed = true
		while taxi_count(index) > wanted:
			_remove_last_taxi(index)
			changed = true
	if changed:
		EventBus.rival_taxis_changed.emit(taxi_count())


## Taxis que saca ahora la empresa index: ninguno si está vencida o comprada (HU-56).
func _wanted_now(index: int) -> int:
	return 0 if Hegemony.is_out(index) else wanted_taxis(index)


func _remove_last_taxi(index: int) -> void:
	for at: int in range(GameState.rival_taxis.size() - 1, -1, -1):
		if GameState.rival_taxis[at].company == index:
			GameState.rival_taxis.remove_at(at)
			return


func _add_taxi(index: int) -> void:
	var rival: RivalCompany = _companies[index]
	var fuel_cost: float = (
		Config.get_float("fuel", "per_unit") * Config.get_float("fuel", "price_per_liter")
	)
	var settings: Dictionary = rival.personality.agent_settings(_seconds_per_unit(), fuel_cost)
	var agent: DriverAgent = DriverAgent.new(rival.base_node, settings)
	agent.router = _routes.find
	agent.order_filter = _wants.bind(rival.personality)
	agent.race_mode = true
	agent.company = rival.id
	# Cada taxi nuevo espera un poco distinto para que no decidan todos a la vez.
	agent.decide_in = rival.personality.decision_s * (taxi_count() + 1)
	var taxi: RivalTaxi = RivalTaxi.new(agent)
	taxi.company = index
	taxi.rest_position = _node_position(rival.base_node)
	agent.took_order.connect(_on_took_order.bind(taxi))
	agent.delivered.connect(_on_delivered.bind(taxi))
	agent.picked_up.connect(
		func(order: Order, contested: bool) -> void:
			EventBus.order_taken.emit(order, rival.id, contested)
	)
	agent.lost_race.connect(_on_lost_race.bind(taxi))
	GameState.rival_taxis.append(taxi)


func _wants(order: Order, personality_now: RivalPersonality) -> bool:
	var min_age: float = Config.get_float("rival", "min_order_age_s")
	return personality_now.wants(order, Services.clock.now_unix(), min_age)


func _on_took_order(order: Order, path: Array[int], taxi: RivalTaxi) -> void:
	taxi.walker = MapPaths.build_walker(World.city_graph, World.city_layout, path)
	EventBus.rival_took_order.emit(order, taxi.company)


## El jugador u otra empresa llegaron primero (HU-47): el taxi queda libre en esa esquina.
func _on_lost_race(order: Order, taxi: RivalTaxi) -> void:
	taxi.walker = null
	taxi.rest_position = _node_position(order.origin)


func _on_delivered(_net: float, taxi: RivalTaxi) -> void:
	if taxi.walker != null:
		taxi.rest_position = taxi.walker.position_at(taxi.walker.total_cost())
		EventBus.rival_delivered.emit(taxi.rest_position, taxi.company)
	GameState.rival_score.add_rival_trip(taxi.company)
	_emit_score()


func _player_trip() -> void:
	GameState.rival_score.add_player_trip()
	_emit_score()


func _emit_score() -> void:
	EventBus.rival_score_changed.emit(player_trips_today(), rival_trips_today())


func _base_node(index: int) -> int:
	var rival: RivalCompany = company(index)
	return World.taxi_start_node if rival == null else rival.base_node


func _seconds_per_unit() -> float:
	return Config.get_float("taxi", "seconds_per_unit")


func _node_position(node_id: int) -> Vector2:
	return MapPaths.node_position(World.city_graph, World.city_layout, node_id)
