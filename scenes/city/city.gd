extends Node2D
## Vista del barrio: dibuja el mapa, prepara la cámara y convierte un toque corto
## sobre una esquina en un comando: abrir el pedido que hay ahí o mover el taxi libre. Tocar
## el edificio de un negocio (HU-48) o la sede (HU-49) abre su panel.

## Un toque que se mueve más que esto (píxeles de pantalla) es arrastre, no toque.
const TAP_MAX_MOVE: float = 24.0
const NO_ORDER: int = -1
## Distancia máxima (píxeles del mundo) entre el toque y el cruce para ir ahí.
const TAP_RADIUS: float = 120.0

var _press_position: Vector2 = Vector2.ZERO
var _pressed_fingers: int = 0
var _multi_touch: bool = false

@onready var _camera: CityCamera = %CityCamera
@onready var _shops: ShopsLayer = $ShopsLayer


func _ready() -> void:
	_camera.setup(World.city_layout.map_rect(), Driving.taxi_position())


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventScreenTouch:
		return
	var touch: InputEventScreenTouch = event
	if touch.pressed:
		_pressed_fingers += 1
		_multi_touch = _multi_touch or _pressed_fingers > 1
		_press_position = touch.position
		return
	_pressed_fingers = maxi(_pressed_fingers - 1, 0)
	var was_tap: bool = (
		not _multi_touch and touch.position.distance_to(_press_position) < TAP_MAX_MOVE
	)
	if _pressed_fingers == 0:
		_multi_touch = false
	if was_tap:
		_on_tap(touch.position)


func _on_tap(screen_position: Vector2) -> void:
	var world_position: Vector2 = get_canvas_transform().affine_inverse() * screen_position
	if HeadquartersLayer.contains(world_position):
		EventBus.hq_tapped.emit()
		return
	var property_id: String = PropertiesLayer.property_at(world_position)
	if not property_id.is_empty():
		EventBus.property_tapped.emit(property_id)
		return
	# Con la capa Negocios apagada, el toque va a la esquina de abajo.
	var shop_id: String = ShopsLayer.shop_at(world_position) if _shops.visible else ""
	if not shop_id.is_empty():
		EventBus.shop_tapped.emit(shop_id)
		return
	var node_id: int = World.city_graph.nearest_node(world_position)
	if node_id == CityGraph.NO_NODE:
		return
	# Solo cuenta si se tocó cerca del cruce (no en medio de una manzana).
	if World.city_graph.node_position(node_id).distance_to(world_position) > TAP_RADIUS:
		return
	var order_id: int = _order_at(node_id)
	if order_id != NO_ORDER:
		EventBus.order_tapped.emit(order_id)
	else:
		Trips.request_free_drive(node_id)


## Pedido visible con origen en esa esquina; NO_ORDER si no hay.
func _order_at(node_id: int) -> int:
	for order: Order in GameState.order_board.visible_orders():
		if order.origin == node_id:
			return order.id
	return NO_ORDER
