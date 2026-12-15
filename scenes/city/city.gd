extends Node2D
## Vista del barrio: dibuja el mapa, prepara la cámara y convierte un toque corto
## sobre una esquina en el comando "ir a" del gestor Driving.

## Un toque que se mueve más que esto (píxeles de pantalla) es arrastre, no toque.
const TAP_MAX_MOVE: float = 24.0

var _press_position: Vector2 = Vector2.ZERO
var _pressed_fingers: int = 0
var _multi_touch: bool = false

@onready var _camera: CityCamera = %CityCamera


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
	var cell: Vector2i = World.city_layout.world_to_grid(world_position)
	var node_id: int = World.city_graph.node_at(cell)
	if node_id != CityGraph.NO_NODE:
		Driving.request_drive_to(node_id)
