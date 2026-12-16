class_name OrdersLayer
extends Node2D
## Dibuja los pedidos visibles: el pasajero en el origen, saludando con un globito de taxi
## (HU-75), con un anillo de tiempo que se acaba a sus pies, el pago estimado y una bandera del
## color de su camisa en el destino. También el viaje aceptado y,
## con un anillo rojo que late, los pasajeros en disputa entre dos empresas (HU-47).
## Arte de relleno.

const PALETTE: Array[Color] = [
	Color(0.95, 0.3, 0.45),
	Color(0.35, 0.8, 0.45),
	Color(0.6, 0.45, 0.95),
	Color(1.0, 0.55, 0.15),
]
const ACTIVE_COLOR: Color = Color(0.2, 0.75, 1.0)
## Pasajero recurrente (HU-28): dorado y con estrella.
const SPECIAL_COLOR: Color = Color(1.0, 0.82, 0.1)
const STAR_OUTER: float = 16.0
const STAR_INNER: float = 7.0
const STAR_OFFSET: Vector2 = Vector2(-30.0, -40.0)
## Los pies del pasajero, un poco abajo del centro del anillo.
const FEET_OFFSET: Vector2 = Vector2(0.0, 12.0)
const MSEC_PER_SECOND: float = 1000.0
const RING_RADIUS: float = 28.0
const RING_WIDTH: float = 6.0
const RING_POINTS: int = 32
const CONTEST_COLOR: Color = Color(1.0, 0.2, 0.2)
const CONTEST_RADIUS: float = 40.0
const CONTEST_WIDTH: float = 5.0
const CONTEST_PULSE_HZ: float = 2.0
const CONTEST_PULSE: float = 6.0
const CONTEST_LABEL_OFFSET: Vector2 = Vector2(-60.0, 70.0)
const CONTEST_LABEL_WIDTH: float = 120.0
const FLAG_SIZE: Vector2 = Vector2(22.0, 16.0)
const FLAG_POLE: float = 34.0
const FLAG_POLE_WIDTH: float = 4.0
const OUTLINE_COLOR: Color = Color(1.0, 1.0, 1.0)
const LABEL_OFFSET: Vector2 = Vector2(-40.0, 40.0)
const LABEL_WIDTH: float = 80.0
const LABEL_FONT_SIZE: int = 26
const LABEL_OUTLINE: int = 6
const LABEL_OUTLINE_COLOR: Color = Color(0.1, 0.1, 0.12)

var _orders: Dictionary = {}


func _ready() -> void:
	EventBus.order_spawned.connect(_on_order_spawned)
	EventBus.order_expired.connect(_on_order_removed)
	EventBus.order_accepted.connect(_on_order_removed)
	EventBus.order_rejected.connect(_on_order_removed)
	EventBus.order_taken.connect(
		func(order: Order, _company: String, _contested: bool) -> void: _on_order_removed(order)
	)
	EventBus.trip_picked_up.connect(_on_trip_changed)
	EventBus.trip_completed.connect(_on_trip_changed)
	for order: Order in GameState.order_board.visible_orders():
		_orders[order.id] = order


func _process(_delta: float) -> void:
	if not _orders.is_empty() or GameState.active_trip != null or _has_contest():
		queue_redraw()


func _has_contest() -> bool:
	var board: OrderBoard = GameState.order_board
	if board == null:
		return false
	for order: Order in board.visible_orders():
		if board.is_contested(order.id):
			return true
	return false


func _on_order_spawned(order: Order) -> void:
	_orders[order.id] = order
	queue_redraw()


func _on_order_removed(order: Order) -> void:
	_orders.erase(order.id)
	queue_redraw()


func _on_trip_changed(_trip: Trip, _on_time: bool = true) -> void:
	queue_redraw()


func _draw() -> void:
	_draw_active_trip()
	var now: float = Services.clock.now_unix()
	var board: OrderBoard = GameState.order_board
	for order: Order in _orders.values():
		# Si un conductor de la flotilla ya va por él, no se ofrece al jugador.
		if board != null and board.is_claimed_by(order.id, Fleet.COMPANY):
			continue
		var color: Color = PALETTE[order.id % PALETTE.size()]
		if order.is_special():
			color = SPECIAL_COLOR
		_draw_flag(_node_position(order.destination), color)
		_draw_pin(_node_position(order.origin), color, order.remaining_ratio(now))
		_draw_pay(_node_position(order.origin), order.pay)
		if order.is_special():
			_draw_star(_node_position(order.origin) + STAR_OFFSET)
	_draw_contested(board, now)


## Pasajeros por los que van dos empresas: anillo rojo que late y la palabra "En disputa".
func _draw_contested(board: OrderBoard, now: float) -> void:
	if board == null:
		return
	var pulse: float = (sin(now * TAU * CONTEST_PULSE_HZ) + 1.0) / 2.0 * CONTEST_PULSE
	var font: Font = ThemeDB.fallback_font
	var align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER
	for order: Order in board.visible_orders():
		if not board.is_contested(order.id):
			continue
		var center: Vector2 = _node_position(order.origin)
		draw_arc(
			center, CONTEST_RADIUS + pulse, 0.0, TAU, RING_POINTS, CONTEST_COLOR, CONTEST_WIDTH
		)
		var at: Vector2 = center + CONTEST_LABEL_OFFSET
		var text: String = tr("ORDER_CONTESTED")
		draw_string_outline(
			font,
			at,
			text,
			align,
			CONTEST_LABEL_WIDTH,
			LABEL_FONT_SIZE,
			LABEL_OUTLINE,
			LABEL_OUTLINE_COLOR
		)
		draw_string(font, at, text, align, CONTEST_LABEL_WIDTH, LABEL_FONT_SIZE, CONTEST_COLOR)


## Viaje aceptado: pasajero esperando (sin anillo) y bandera del destino, en color de viaje.
func _draw_active_trip() -> void:
	var trip: Trip = GameState.active_trip
	if trip == null:
		return
	_draw_flag(_node_position(trip.order.destination), ACTIVE_COLOR)
	if trip.phase != Trip.Phase.TO_DESTINATION:
		_draw_pin(_node_position(trip.order.origin), ACTIVE_COLOR, 0.0)


func _draw_pin(center: Vector2, color: Color, remaining: float) -> void:
	# Anillo de tiempo a los pies del pasajero.
	draw_arc(center, RING_RADIUS, 0.0, TAU, RING_POINTS, OUTLINE_COLOR, RING_WIDTH + 2.0)
	var end_angle: float = -PI / 2.0 + TAU * remaining
	draw_arc(center, RING_RADIUS, -PI / 2.0, end_angle, RING_POINTS, color, RING_WIDTH)
	var seconds: float = Time.get_ticks_msec() / MSEC_PER_SECOND
	StreetArt.draw_passenger(self, center + FEET_OFFSET, color, seconds + center.x)


func _draw_star(center: Vector2) -> void:
	var points: PackedVector2Array = []
	for i: int in 10:
		var radius: float = STAR_OUTER if i % 2 == 0 else STAR_INNER
		var angle: float = -PI / 2.0 + i * PI / 5.0
		points.append(center + Vector2(cos(angle), sin(angle)) * radius)
	draw_colored_polygon(points, SPECIAL_COLOR)
	points.append(points[0])
	draw_polyline(points, OUTLINE_COLOR, 2.0)


func _draw_flag(base: Vector2, color: Color) -> void:
	var top: Vector2 = base - Vector2(0.0, FLAG_POLE)
	draw_line(base, top, OUTLINE_COLOR, FLAG_POLE_WIDTH)
	draw_rect(Rect2(top, FLAG_SIZE), color)


func _draw_pay(origin: Vector2, pay: BigNumber) -> void:
	var font: Font = ThemeDB.fallback_font
	var text: String = tr("ORDER_PAY") % pay.to_short_string()
	var at: Vector2 = origin + LABEL_OFFSET
	var align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER
	draw_string_outline(
		font, at, text, align, LABEL_WIDTH, LABEL_FONT_SIZE, LABEL_OUTLINE, LABEL_OUTLINE_COLOR
	)
	draw_string(font, at, text, align, LABEL_WIDTH, LABEL_FONT_SIZE)


func _node_position(node_id: int) -> Vector2:
	return World.city_layout.grid_to_world(World.city_graph.node_grid_position(node_id))
