extends Node
## Gestor del dominio por zonas (HU-35): cuenta los viajes del jugador, sus conductores y el
## las empresas rivales (HU-55) en el barrio donde terminan, decide quién controla cada barrio y paga el ingreso
## pasivo de los barrios propios.
##
## Flujo: trip_completed / driver_delivered / rival_delivered / sim_ticked -> Zones ->
## GameState.zone_board -> EventBus.


func _ready() -> void:
	EventBus.trip_completed.connect(
		func(trip: Trip, _on_time: bool) -> void: _on_player_trip(trip.order.destination)
	)
	EventBus.driver_delivered.connect(
		func(_amount: BigNumber, at: Vector2) -> void: _on_player_trip(_node_at(at))
	)
	EventBus.rival_delivered.connect(_on_rival_trip)
	EventBus.sim_ticked.connect(advance)
	start()


## Partida nueva: nadie controla ningún barrio.
func start() -> void:
	GameState.zone_board = ZoneBoard.new(
		World.district_map.size(), Housing.day_seconds(), _window_days(), Rivals.company_count()
	)
	GameState.zone_pending_s = 0.0


## Carga el dominio de una partida guardada (lo usa SaveGame); si no calza, empieza en cero.
func restore(data: Dictionary, pending_s: float) -> void:
	start()
	if not data.is_empty() and not GameState.zone_board.restore(data):
		push_warning("El dominio por zonas guardado no calza con los barrios; empieza de cero.")
	GameState.zone_pending_s = clampf(pending_s, 0.0, _pay_every_s())


## Tablero de barrios.
func board() -> ZoneBoard:
	return GameState.zone_board


## true si el jugador controla el barrio con ese id.
func player_owns(district_id: String) -> bool:
	var index: int = World.district_map.index_of(district_id)
	return GameState.zone_board.owner(index) == ZoneBoard.Owner.PLAYER


## Multiplicador de la panadería: más alto si su barrio es del jugador.
func bakery_factor() -> float:
	var district_id: String = str(Config.get_section("zones").get("bakery_district", ""))
	return Config.get_float("zones", "bakery_bonus") if player_owns(district_id) else 1.0


## Avanza seconds de juego: borra días viejos y paga el ingreso pasivo cada pay_every_s.
func advance(seconds: float) -> void:
	var board_now: ZoneBoard = GameState.zone_board
	var before: PackedInt32Array = _owners()
	for district: int in board_now.advance(seconds):
		EventBus.zone_owner_changed.emit(district, board_now.owner(district), before[district])
	GameState.zone_pending_s += maxf(seconds, 0.0)
	if GameState.zone_pending_s < _pay_every_s():
		return
	var amount: float = ZoneBoard.income(
		board_now.player_count(),
		Config.get_float("zones", "income_per_minute"),
		GameState.zone_pending_s
	)
	GameState.zone_pending_s = 0.0
	if amount > 0.0:
		GameState.add_money(BigNumber.from_float(amount))
		EventBus.zones_paid.emit(amount)


func _on_player_trip(node_id: int) -> void:
	_count(node_id, -1)


func _on_rival_trip(at: Vector2, company: int) -> void:
	_count(_node_at(at), company)


## Suma un viaje en el barrio de node_id: del jugador si rival es -1, si no de esa empresa.
func _count(node_id: int, rival: int) -> void:
	var district: int = _district_of(node_id)
	if district == DistrictMap.NO_DISTRICT:
		return
	var board_now: ZoneBoard = GameState.zone_board
	var previous: int = board_now.owner(district)
	var changed: bool = (
		board_now.add_player(district) if rival < 0 else board_now.add_rival(district, rival)
	)
	if changed:
		EventBus.zone_owner_changed.emit(district, board_now.owner(district), previous)


func _district_of(node_id: int) -> int:
	if not World.city_graph.has_node(node_id):
		return DistrictMap.NO_DISTRICT
	return World.district_map.index_at(World.city_graph.node_grid_position(node_id))


func _node_at(world_position: Vector2) -> int:
	return World.city_graph.node_at(World.city_layout.world_to_grid(world_position))


func _owners() -> PackedInt32Array:
	var owners: PackedInt32Array = PackedInt32Array()
	for district: int in GameState.zone_board.district_count:
		owners.append(GameState.zone_board.owner(district))
	return owners


func _window_days() -> int:
	return int(Config.get_float("zones", "window_days"))


func _pay_every_s() -> float:
	return Config.get_float("zones", "pay_every_s")
