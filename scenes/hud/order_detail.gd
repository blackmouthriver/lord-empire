class_name OrderDetail
extends PanelContainer
## Detalle de un pedido tocado: origen y destino con su barrio, pago, tiempo y distancia, con Aceptar y Rechazar.
##
## Solo muestra y envía comandos al gestor Trips; nunca cambia el estado.

const WARNING_COLOR: Color = Color(1.0, 0.75, 0.3)
const ERROR_COLOR: Color = Color(1.0, 0.45, 0.45)

var _order_id: int = -1

@onready var _title: Label = %DetailTitle
@onready var _route: Label = %DetailRoute
@onready var _info: Label = %DetailInfo
@onready var _warning: Label = %DetailWarning
@onready var _accept: Button = %AcceptButton
@onready var _reject: Button = %RejectButton
@onready var _close: Button = %CloseButton


func _ready() -> void:
	hide()
	_title.text = tr("ORDER_DETAIL_TITLE")
	_accept.text = tr("ORDER_ACCEPT")
	_reject.text = tr("ORDER_REJECT")
	_close.text = tr("CLOSE")
	_accept.pressed.connect(_on_accept_pressed)
	_reject.pressed.connect(_on_reject_pressed)
	_close.pressed.connect(hide)
	EventBus.order_tapped.connect(_on_order_tapped)
	EventBus.order_expired.connect(_on_order_gone)
	EventBus.order_taken.connect(
		func(order: Order, _company: String, _contested: bool) -> void: _on_order_gone(order)
	)


func _on_order_tapped(order_id: int) -> void:
	var info: TripPreview = Trips.preview(order_id)
	if info == null:
		return
	_order_id = order_id
	var order: Order = info.order
	_title.text = tr("ORDER_DETAIL_TITLE")
	if order.is_special():
		_title.text = tr("ORDER_SPECIAL_TITLE") % Passengers.passenger_name(order)
	_route.text = (
		tr("ORDER_DETAIL_ROUTE") % [_corner_name(order.origin), _corner_name(order.destination)]
	)
	_info.text = (
		tr("ORDER_DETAIL_INFO")
		% [order.pay.to_short_string(), roundi(order.time_limit_s), order.distance]
	)
	_accept.disabled = not info.can_accept()
	_show_warning(info)
	show()


func _show_warning(info: TripPreview) -> void:
	var text: String = ""
	var color: Color = WARNING_COLOR
	if info.accept_check == TripRules.AcceptCheck.BUSY:
		text = tr("ORDER_BUSY")
		color = ERROR_COLOR
	elif info.accept_check == TripRules.AcceptCheck.CHAUFFEUR:
		text = tr("CHAUFFEUR_ORDER_BLOCKED")
		color = ERROR_COLOR
	elif info.accept_check == TripRules.AcceptCheck.BROKEN:
		text = tr("WEAR_BROKEN")
		color = ERROR_COLOR
	elif info.accept_check == TripRules.AcceptCheck.NO_ROUTE:
		text = tr("ORDER_NO_ROUTE_TO_ORIGIN")
		color = ERROR_COLOR
	elif not info.fuel_enough:
		text = tr("FUEL_WARNING")
	elif Garage.is_risky():
		text = tr("WEAR_WARNING")
	_warning.text = text
	_warning.add_theme_color_override("font_color", color)
	_warning.visible = not text.is_empty()


func _on_accept_pressed() -> void:
	Trips.accept(_order_id)
	hide()


func _on_reject_pressed() -> void:
	Trips.reject(_order_id)
	hide()


func _on_order_gone(order: Order) -> void:
	if visible and order.id == _order_id:
		hide()


## Nombre de una esquina con su barrio (HU-34): las dos calles que se cruzan, por ejemplo
## "Insurgentes y Álvaro Obregón (Roma)" (HU-74).
func _corner_name(node_id: int) -> String:
	var names: Array[String] = World.city_graph.street_names_at(node_id)
	var corner: String = tr("ORDER_CORNER_UNKNOWN")
	if names.size() >= 2:
		corner = tr("ORDER_CORNER_STREETS") % [names[0], names[1]]
	elif names.size() == 1:
		corner = names[0]
	var district: District = World.district_of_node(node_id)
	if district == null:
		return corner
	return tr("ORDER_CORNER_DISTRICT") % [corner, tr(district.name_key)]
