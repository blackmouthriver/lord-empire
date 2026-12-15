class_name DriverTaxiView
extends Node2D
## Taxis de los conductores contratados (HU-22): se dibujan igual que el del jugador pero de
## otro color, y siguen las posiciones que calcula el gestor Fleet. Arte de relleno.
##
## RivalTaxiView usa el mismo dibujo con los taxis rivales, cada uno del color de su empresa.

const BODY_COLOR: Color = Color(0.2, 0.75, 0.95)
## Distancia mínima para cambiar hacia dónde mira (evita temblores cuando está quieto).
const MIN_TURN_DISTANCE: float = 0.5

var _positions: Array[Vector2] = []
var _angles: Array[float] = []


func _ready() -> void:
	EventBus.driver_hired.connect(func(_first_time: bool) -> void: _sync())
	EventBus.driver_left.connect(func(_fired: bool) -> void: _sync())
	_sync()


func _process(_delta: float) -> void:
	if _positions.size() != _count():
		_sync()
	if _positions.is_empty():
		return
	for index: int in _positions.size():
		var target: Vector2 = _position_of(index)
		var step: Vector2 = target - _positions[index]
		if step.length() > MIN_TURN_DISTANCE:
			# El dibujo mira hacia arriba; se gira para mirar hacia donde avanza.
			_angles[index] = step.angle() + PI / 2.0
		_positions[index] = target
	queue_redraw()


## Cuántos taxis se dibujan.
func _count() -> int:
	return Fleet.driver_count()


## Dónde está el taxi index.
func _position_of(index: int) -> Vector2:
	return Fleet.driver_position(index)


## Color de la carrocería del taxi index.
func _body_color(_index: int) -> Color:
	return BODY_COLOR


func _sync() -> void:
	_positions.clear()
	_angles.clear()
	for index: int in _count():
		_positions.append(_position_of(index))
		_angles.append(0.0)
	queue_redraw()


func _draw() -> void:
	for index: int in _positions.size():
		draw_set_transform(_positions[index], _angles[index])
		_draw_taxi(_body_color(index))
	draw_set_transform(Vector2.ZERO)


func _draw_taxi(body_color: Color) -> void:
	var body: Vector2 = TaxiView.BODY_SIZE
	var front: Vector2 = TaxiView.FRONT_SIZE
	draw_rect(Rect2(-body / 2.0, body), body_color)
	draw_rect(Rect2(Vector2(-front.x / 2.0, -body.y / 2.0), front), TaxiView.FRONT_COLOR)
	draw_rect(Rect2(-TaxiView.ROOF_SIZE / 2.0, TaxiView.ROOF_SIZE), TaxiView.ROOF_COLOR)
	draw_rect(Rect2(-TaxiView.SIGN_SIZE / 2.0, TaxiView.SIGN_SIZE), TaxiView.SIGN_COLOR)
