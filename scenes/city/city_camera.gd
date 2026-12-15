class_name CityCamera
extends Camera2D
## Cámara del barrio: arrastrar con un dedo mueve, pellizcar con dos hace zoom y,
## mientras el taxi va en camino, lo sigue.
##
## Las reglas (topes de zoom y no salir del mapa) están en core/camera/camera_limits.gd. El mapa
## se ve entre las barras fijas de arriba y abajo (HudLayout): la cámara se corre para que
## ninguna tape el borde del mapa.

var _map_rect: Rect2 = Rect2()
var _zoom_min: float = 1.0
var _zoom_max: float = 1.0
var _wheel_step: float = 1.0
var _touches: Dictionary = {}
var _pinch_start_distance: float = 0.0
var _pinch_start_zoom: float = 1.0
var _follow_sharpness: float = 1.0
var _follow_pause_s: float = 0.0
var _pause_left_s: float = 0.0
var _follow_target: Vector2 = Vector2.ZERO
var _following: bool = false


## Prepara la cámara para un mapa y la centra en focus.
func setup(map_rect: Rect2, focus: Vector2) -> void:
	_map_rect = map_rect
	_zoom_min = Config.get_float("camera", "zoom_min")
	_zoom_max = Config.get_float("camera", "zoom_max")
	_wheel_step = Config.get_float("camera", "wheel_step")
	_follow_sharpness = Config.get_float("camera", "follow_sharpness")
	_follow_pause_s = Config.get_float("camera", "follow_pause_after_drag_s")
	EventBus.taxi_moved.connect(_on_taxi_moved)
	EventBus.taxi_route_changed.connect(_on_route_changed)
	position = focus
	_set_zoom_level(Config.get_float("camera", "zoom_start"))
	get_viewport().size_changed.connect(_apply_limits)


## Mientras el taxi va en camino, la cámara lo sigue suave; si el jugador arrastra,
## deja de seguirlo unos segundos.
func _process(delta: float) -> void:
	_pause_left_s = maxf(_pause_left_s - delta, 0.0)
	if not _following or _pause_left_s > 0.0:
		return
	position = CameraLimits.follow_step(position, _follow_target, delta, _follow_sharpness)
	_apply_limits()


func _on_taxi_moved(world_position: Vector2, _heading: Vector2) -> void:
	_follow_target = world_position


func _on_route_changed(points: PackedVector2Array) -> void:
	_following = not points.is_empty()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_on_touch(event as InputEventScreenTouch)
	elif event is InputEventScreenDrag:
		_on_drag(event as InputEventScreenDrag)
	elif event is InputEventMouseButton:
		_on_mouse_wheel(event as InputEventMouseButton)


func _on_touch(event: InputEventScreenTouch) -> void:
	if event.pressed:
		_touches[event.index] = event.position
	else:
		_touches.erase(event.index)
	if _touches.size() == 2:
		_pinch_start_distance = _touch_distance()
		_pinch_start_zoom = zoom.x


func _on_drag(event: InputEventScreenDrag) -> void:
	_touches[event.index] = event.position
	_pause_left_s = _follow_pause_s
	if _touches.size() == 1:
		position -= event.relative / zoom.x
		_apply_limits()
	elif _touches.size() == 2:
		_set_zoom_level(
			CameraLimits.pinch_zoom(_pinch_start_zoom, _pinch_start_distance, _touch_distance())
		)


## Rueda del ratón en el PC: acerca o aleja, como pellizcar.
func _on_mouse_wheel(event: InputEventMouseButton) -> void:
	if not event.pressed:
		return
	if event.button_index == MOUSE_BUTTON_WHEEL_UP:
		_set_zoom_level(zoom.x * _wheel_step)
	elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		_set_zoom_level(zoom.x / _wheel_step)


func _touch_distance() -> float:
	var points: Array = _touches.values()
	var first: Vector2 = points[0]
	var second: Vector2 = points[1]
	return first.distance_to(second)


func _set_zoom_level(level: float) -> void:
	var viewport_size: Vector2 = _usable_size()
	var fit: float = CameraLimits.min_zoom_to_fit(viewport_size, _map_rect.size)
	var clamped: float = CameraLimits.clamp_zoom(level, maxf(_zoom_min, fit), _zoom_max)
	zoom = Vector2(clamped, clamped)
	_apply_limits()


func _apply_limits() -> void:
	offset = CameraLimits.inset_offset(HudLayout.top_height(), HudLayout.bottom_height(), zoom.x)
	position = CameraLimits.clamp_center(position, _usable_size(), zoom.x, _map_rect)


func _usable_size() -> Vector2:
	return CameraLimits.usable_size(
		get_viewport_rect().size, HudLayout.top_height(), HudLayout.bottom_height()
	)
