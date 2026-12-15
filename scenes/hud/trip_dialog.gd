class_name TripDialog
extends PanelContainer
## Diálogo de recoger y dejar al pasajero (HU-59): al llegar al origen, "Recoger a ..." con el
## tiempo que el pasajero espera; al llegar al destino, "Dejar a ..." con el pago y la
## calificación del servicio (HU-58). Solo dibuja
## y manda Trips.pick_up_passenger(); se arma en código.

const HEIGHT: float = 190.0
## Espacio que deja sobre las barras de abajo para el aviso del duelo.
const DUEL_GAP: float = 72.0
const SIDE_MARGIN: float = 24.0
const FONT_SIZE: int = 26
const BUTTON_HEIGHT: float = 64.0
const BACKGROUND: Color = Color(0.1, 0.16, 0.24, 0.95)

var _label: Label
var _button: Button
## Segundos que le quedan al aviso de "dejar" antes de cerrarse solo.
var _close_in: float = 0.0
## Lo que pagó el último viaje (trip_paid llega justo antes de trip_completed).
var _last_paid: String = ""
## Estrellas y comentario del último viaje (HU-58; llegan antes del pago).
var _last_rating: String = ""


func _ready() -> void:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = BACKGROUND
	style.set_corner_radius_all(16)
	style.set_content_margin_all(12)
	add_theme_stylebox_override("panel", style)
	var column: VBoxContainer = VBoxContainer.new()
	add_child(column)
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", FONT_SIZE)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_label)
	_button = Button.new()
	_button.custom_minimum_size = Vector2(0.0, BUTTON_HEIGHT)
	_button.add_theme_font_size_override("font_size", FONT_SIZE)
	_button.pressed.connect(_on_pressed)
	column.add_child(_button)
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	offset_left = SIDE_MARGIN
	offset_right = -SIDE_MARGIN
	var gap: float = HudLayout.bottom_height() + DUEL_GAP
	offset_top = -gap - HEIGHT
	offset_bottom = -gap
	hide()
	# Por encima de los botones del mapa: recoger al pasajero es lo más urgente.
	move_to_front.call_deferred()
	EventBus.trip_at_pickup.connect(func(_trip: Trip) -> void: _show_pickup())
	EventBus.trip_picked_up.connect(func(_trip: Trip) -> void: hide())
	EventBus.trip_failed.connect(func(_trip: Trip) -> void: hide())
	EventBus.trip_rated.connect(
		func(stars: int, comment_key: String) -> void:
			_last_rating = (
				"★".repeat(stars)
				+ "☆".repeat(ServiceRating.MAX_STARS - stars)
				+ " "
				+ tr(comment_key)
			)
	)
	EventBus.trip_paid.connect(
		func(amount: BigNumber, _at: Vector2) -> void: _last_paid = amount.to_short_string()
	)
	EventBus.trip_completed.connect(func(trip: Trip, _on_time: bool) -> void: _show_dropoff(trip))


func _process(delta: float) -> void:
	var trip: Trip = GameState.active_trip
	if trip != null and trip.phase == Trip.Phase.AT_PICKUP:
		_label.text = _pickup_text(trip)
	elif _close_in > 0.0:
		_close_in -= delta
		if _close_in <= 0.0:
			hide()


func _show_pickup() -> void:
	var trip: Trip = GameState.active_trip
	if trip == null:
		return
	_close_in = 0.0
	_label.text = _pickup_text(trip)
	_button.text = _say("TRIP_PICK_UP", trip.order, [])
	show()


func _pickup_text(trip: Trip) -> String:
	var left: int = ceili(maxf(Config.get_float("orders", "pickup_wait_s") - trip.waited_s, 0.0))
	return _say("TRIP_WAITING", trip.order, [left])


func _show_dropoff(trip: Trip) -> void:
	_label.text = _say("TRIP_PAID", trip.order, [_last_paid]) + "\n" + _last_rating
	_button.text = _say("TRIP_DROP_OFF", trip.order, [])
	_close_in = Config.get_float("orders", "dropoff_show_s")
	show()


func _on_pressed() -> void:
	if not Trips.pick_up_passenger():
		hide()


## Texto key con el nombre del pasajero; sin nombre usa la versión key_ANY ("al pasajero").
func _say(key: String, order: Order, args: Array) -> String:
	var who: String = Passengers.passenger_name(order)
	if who.is_empty():
		return tr(key + "_ANY") % args if not args.is_empty() else tr(key + "_ANY")
	return tr(key) % ([who] + args)
