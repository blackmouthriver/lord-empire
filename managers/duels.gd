extends Node
## Gestor de los duelos de fin de capítulo (HU-30): cuando toca, pone un pedido VIP y el taxi de
## Salgado sale por él. El jugador gana si lo recoge antes y lo deja a tiempo; si pierde, hay
## revancha después de unos viajes. El tiempo corre con los ticks del juego (no en pausa).
##
## Flujo: trip_completed -> Duels -> OrderBoard -> EventBus -> escenas; victoria -> Chapters.

var _race: DuelRace = null
var _order_id: int = -1
var _chapter_index: int = -1
var _elapsed: float = 0.0


func _ready() -> void:
	EventBus.trip_completed.connect(_on_trip_completed)
	# Llegar primero al VIP es lo que cuenta, aunque el jugador lo recoja un poco después (HU-59).
	EventBus.trip_at_pickup.connect(_on_picked_up)
	EventBus.trip_failed.connect(_on_trip_failed)
	EventBus.order_expired.connect(_on_order_expired)
	EventBus.sim_ticked.connect(_on_sim_ticked)
	start()


## Sin duelo en curso (partida nueva o al cargar: un duelo a medias se repite después).
func start() -> void:
	_race = null
	_order_id = -1
	_chapter_index = -1
	_elapsed = 0.0


## true si hay un duelo en curso.
func is_running() -> bool:
	return _race != null


## Segundos que le quedan al jugador para recoger al VIP (0 si no hay duelo o ya lo recogió).
func remaining() -> float:
	return 0.0 if _race == null else _race.remaining(_elapsed)


## true si el jugador ya recogió al VIP del duelo en curso.
func has_vip() -> bool:
	return _race != null and _race.picked_up


## Si toca, empieza el duelo del capítulo: pone el pedido VIP. Devuelve el pedido o null.
func try_start() -> Order:
	var spec: DuelSpec = Chapters.due_duel()
	var board: OrderBoard = GameState.order_board
	if spec == null or spec.kind != DuelSpec.Kind.VIP_RACE:
		return null
	if _race != null or board == null or Trips.has_active_trip() or Chauffeur.has_driver():
		return null
	var order: Order = board.spawn_extra(Services.clock.now_unix())
	if order == null:
		return null
	order.passenger_id = DuelRace.VIP_ID
	order.pay = order.pay.multiply_float(spec.pay_factor)
	var preview: TripPreview = Trips.preview(order.id)
	var seconds: float = DuelRace.rival_seconds(
		0 if preview == null else preview.pickup_distance,
		Garage.current_spec().seconds_per_unit,
		Config.get_float("duel", "slack"),
		Config.get_float("duel", "accept_s"),
		Config.get_float("duel", "min_s")
	)
	_race = DuelRace.new(_elapsed + seconds)
	_order_id = order.id
	_chapter_index = GameState.chapter_index
	EventBus.order_spawned.emit(order)
	EventBus.duel_started.emit(order, seconds)
	return order


func _on_sim_ticked(tick_seconds: float) -> void:
	_elapsed += tick_seconds
	if _race != null and _race.tick(_elapsed) == DuelRace.Result.LOST:
		_lose()


func _on_picked_up(trip: Trip) -> void:
	if not _is_duel_order(trip.order):
		return
	if _race.pick_up(_elapsed) == DuelRace.Result.LOST:
		_lose()
	else:
		EventBus.duel_picked_up.emit()


func _on_trip_completed(trip: Trip, on_time: bool) -> void:
	if not _is_duel_order(trip.order):
		try_start()
		return
	if _race.deliver(on_time) == DuelRace.Result.WON:
		_win()
	else:
		_lose()


func _on_trip_failed(trip: Trip) -> void:
	if _is_duel_order(trip.order):
		_race.fail()
		_lose()


func _on_order_expired(order: Order) -> void:
	if _is_duel_order(order):
		_race.fail()
		_lose()


func _is_duel_order(order: Order) -> bool:
	return _race != null and order != null and order.id == _order_id and order.is_special()


func _win() -> void:
	var chapter_index: int = _chapter_index
	var chapter: Chapter = Chapters.book().chapter(chapter_index)
	start()
	if chapter != null and chapter.duel != null:
		Rewards.grant(chapter.duel.reward)
	Chapters.finish_duel()
	EventBus.duel_finished.emit(true, chapter_index)


## Salgado se lleva al VIP: el pedido sale del tablero o, si ya iba por él, el viaje se pierde.
func _lose() -> void:
	var order_id: int = _order_id
	var chapter_index: int = _chapter_index
	start()
	var board: OrderBoard = GameState.order_board
	var order: Order = null if board == null else board.find(order_id)
	if order != null:
		board.remove(order_id)
		EventBus.order_expired.emit(order)
	var trip: Trip = GameState.active_trip
	if trip != null and trip.order.id == order_id:
		Trips.cancel_active_trip()
	Chapters.restart_duel_wait()
	EventBus.duel_finished.emit(false, chapter_index)
