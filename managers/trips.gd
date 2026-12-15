extends Node
## Gestor de viajes: aceptar o rechazar pedidos, recoger al pasajero y llevarlo al destino.
##
## Flujo: escena -> accept()/reject() -> reglas de core -> Driving -> EventBus -> escenas.


func _ready() -> void:
	EventBus.taxi_arrived.connect(_on_taxi_arrived)
	EventBus.taxi_out_of_fuel.connect(_fail_active_trip)
	EventBus.taxi_broke_down.connect(_fail_active_trip)
	EventBus.order_taken.connect(_on_order_taken)
	start()


## Partida nueva: sin viaje y reputación inicial.
func start() -> void:
	GameState.active_trip = null
	GameState.reputation = int(Config.get_float("reputation", "start"))
	EventBus.reputation_changed.emit(GameState.reputation)


## Carga reputación y viaje en curso de una partida guardada (lo usa SaveGame) y vuelve a
## mandar el taxi a donde iba. Con el taxi varado no hay viaje.
func restore(trip: Trip, reputation: int) -> void:
	GameState.reputation = reputation
	EventBus.reputation_changed.emit(reputation)
	GameState.active_trip = null if GameState.stranded else trip
	if GameState.active_trip != null:
		Driving.request_drive_to(trip.current_target())


## true si hay un viaje en curso.
func has_active_trip() -> bool:
	return GameState.active_trip != null


## Datos para el detalle de un pedido visible; null si ya no está.
func preview(order_id: int) -> TripPreview:
	var order: Order = GameState.order_board.find(order_id)
	if order == null:
		return null
	var pickup: Route = Dijkstra.find_route(World.city_graph, GameState.taxi_node, order.origin)
	var check: TripRules.AcceptCheck = TripRules.check_accept(
		has_active_trip(), pickup.is_found(), GameState.broken, Chauffeur.has_driver()
	)
	var pickup_distance: int = pickup.nodes.size() - 1 if pickup.is_found() else 0
	var per_unit: float = Garage.current_spec().fuel_per_unit
	var enough: bool = TripRules.is_fuel_enough(
		GameState.fuel, pickup_distance, order.distance, per_unit
	)
	return TripPreview.new(order, pickup_distance, check, enough)


## Comando: aceptar un pedido. false si no se puede (taxi ocupado, sin ruta o ya no existe).
func accept(order_id: int) -> bool:
	var info: TripPreview = preview(order_id)
	var board: OrderBoard = GameState.order_board
	if info == null or not info.can_accept() or board.is_claimed_by(order_id, Fleet.COMPANY):
		return false
	# Carrera (HU-47): el pedido queda marcado y lo recoge quien llegue primero. Los pasajeros
	# especiales solo viajan con el jugador, así que salen del tablero de una vez.
	if info.order.is_special():
		board.remove(order_id)
	else:
		board.claim(order_id, Fleet.COMPANY)
	GameState.active_trip = Trip.new(info.order, Services.clock.now_unix())
	EventBus.order_accepted.emit(info.order)
	Driving.request_drive_to(info.order.origin)
	return true


## Comando: rechazar un pedido visible. Baja la reputación. false si ya no existe.
func reject(order_id: int) -> bool:
	var order: Order = GameState.order_board.find(order_id)
	if order == null:
		return false
	GameState.order_board.remove(order_id)
	change_reputation(-int(Config.get_float("reputation", "reject_penalty")))
	EventBus.order_rejected.emit(order)
	return true


## Comando: mover el taxi libre a una esquina. false si hay viaje en curso o no hay ruta.
func request_free_drive(node_id: int) -> bool:
	if has_active_trip():
		return false
	return Driving.request_drive_to(node_id)


func _on_taxi_arrived(node_id: int) -> void:
	var trip: Trip = GameState.active_trip
	if trip == null or node_id != trip.current_target():
		return
	if trip.phase == Trip.Phase.TO_PICKUP:
		Orders.take(trip.order.id, Fleet.COMPANY)
		trip.pick_up()
		EventBus.trip_picked_up.emit(trip)
		if GameState.active_trip == trip:
			Driving.request_drive_to(trip.order.destination)
		return
	_complete(trip)


## Deja al pasajero: cobra (completo o una parte si es tarde) y ajusta la reputación.
func _complete(trip: Trip) -> void:
	var on_time: bool = not trip.is_late(Services.clock.now_unix())
	var late_ratio: float = Config.get_float("orders", "late_pay_ratio")
	var paid: BigNumber = Fare.payout(trip.order.pay, on_time, late_ratio)
	GameState.active_trip = null
	GameState.add_money(paid)
	var bonus: int = int(Config.get_float("reputation", "on_time_bonus"))
	var penalty: int = int(Config.get_float("reputation", "late_penalty"))
	change_reputation(Fare.reputation_delta(on_time, bonus, penalty))
	EventBus.trip_paid.emit(paid, Driving.taxi_position())
	EventBus.trip_completed.emit(trip, on_time)


## Comando: el viaje en curso se pierde (por ejemplo, Salgado se llevó al VIP del duelo).
func cancel_active_trip() -> void:
	_fail_active_trip()


## Sin gasolina o con el taxi averiado, el viaje en curso se pierde.
func _fail_active_trip() -> void:
	var trip: Trip = GameState.active_trip
	if trip == null:
		return
	GameState.order_board.release(trip.order.id, Fleet.COMPANY)
	GameState.active_trip = null
	EventBus.trip_failed.emit(trip)


## Otra empresa recogió al pasajero que el jugador iba a buscar (HU-47): el viaje se pierde
## sin bajar la reputación; el taxi termina el tramo hasta la esquina y queda libre.
func _on_order_taken(order: Order, company: String, _contested: bool) -> void:
	var trip: Trip = GameState.active_trip
	if trip == null or company == Fleet.COMPANY or trip.order.id != order.id:
		return
	if trip.phase != Trip.Phase.TO_PICKUP:
		return
	GameState.active_trip = null
	EventBus.race_lost.emit(order)


## Cambia la reputación en delta dentro de sus límites (también la usan los negocios, HU-37).
func change_reputation(delta: int) -> void:
	var minimum: int = int(Config.get_float("reputation", "min"))
	var maximum: int = int(Config.get_float("reputation", "max"))
	GameState.reputation = Reputation.apply(GameState.reputation, delta, minimum, maximum)
	EventBus.reputation_changed.emit(GameState.reputation)
