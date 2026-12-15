extends Node
## Gestor de los pasajeros recurrentes (HU-28): cada [passengers.trips_between] viajes normales
## aparece un pedido con estrella de un pasajero con historia. Solo el jugador puede llevarlo
## (conductores y rival lo ignoran). Al terminarlo se ve su diálogo y deja un premio.
##
## Flujo: trip_completed -> Passengers -> OrderBoard.spawn_extra -> EventBus -> escenas.

const DATA_PATH: String = "res://data/story/passengers.json"

var _book: PassengerBook = null
## Pedido especial que está en el tablero ahora; -1 si no hay.
var _special_id: int = -1


func _ready() -> void:
	var data: Dictionary = Config.load_json(DATA_PATH)
	var list: Variant = data.get("passengers")
	_book = PassengerBook.from_list(list if list is Array else [])
	if _book == null:
		push_error("Los pasajeros de %s no son válidos." % DATA_PATH)
	EventBus.trip_completed.connect(_on_trip_completed)
	start()


## Partida nueva: nadie ha viajado todavía.
func start() -> void:
	restore({}, 0)


## Carga el avance de una partida guardada (lo usa SaveGame). Un avance raro vuelve a cero.
func restore(progress: Dictionary, trips_since: int) -> void:
	var valid: bool = _book != null and _book.is_valid_progress(progress)
	GameState.passenger_progress = progress.duplicate() if valid else {}
	GameState.trips_since_special = maxi(trips_since, 0)
	_special_id = -1


## El libro de pasajeros.
func book() -> PassengerBook:
	return _book


## Viajes especiales hechos con el pasajero id.
func done(id: String) -> int:
	var story: PassengerStory = null if _book == null else _book.find(id)
	return 0 if story == null else PassengerBook.done(GameState.passenger_progress, story)


## Nombre del pasajero de un pedido especial (ya traducido); vacío si es normal.
func passenger_name(order: Order) -> String:
	if order.passenger_id == DuelRace.VIP_ID:
		return tr("DUEL_VIP")
	var story: PassengerStory = null if _book == null else _book.find(order.passenger_id)
	return "" if story == null else tr(story.name_key)


## Si toca, pone en el tablero el viaje especial del próximo pasajero. Devuelve el pedido o null.
func try_spawn() -> Order:
	var board: OrderBoard = GameState.order_board
	if _book == null or board == null or board.find(_special_id) != null:
		return null
	if GameState.trips_since_special < int(Config.get_float("passengers", "trips_between")):
		return null
	var story: PassengerStory = _book.next_due(GameState.passenger_progress, GameState.level)
	if story == null:
		return null
	var now: float = Services.clock.now_unix()
	var order: Order = board.spawn_extra(now)
	if order == null:
		return null
	order.passenger_id = story.id
	order.story_step = PassengerBook.done(GameState.passenger_progress, story)
	order.pay = order.pay.multiply_float(Config.get_float("passengers", "pay_factor"))
	var lifetime: float = (order.expires_at - now) * Config.get_float("passengers", "expire_factor")
	order.expires_at = now + lifetime
	_special_id = order.id
	EventBus.order_spawned.emit(order)
	EventBus.passenger_waiting.emit(order)
	return order


func _on_trip_completed(trip: Trip, _on_time: bool) -> void:
	if not trip.order.is_special():
		GameState.trips_since_special += 1
		try_spawn()
		return
	var story: PassengerStory = null if _book == null else _book.find(trip.order.passenger_id)
	if story == null:
		return
	var step: int = PassengerBook.done(GameState.passenger_progress, story)
	if step >= story.step_count():
		return
	GameState.passenger_progress[story.id] = step + 1
	GameState.trips_since_special = 0
	var reward: Reward = story.step_rewards[step]
	Rewards.grant(reward)
	EventBus.passenger_trip_done.emit(story.id, step, reward)
