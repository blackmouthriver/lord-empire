class_name DriverTaxiView
extends Node2D
## Taxis de los conductores contratados (HU-22): se dibujan con StreetArt, con la pintura de
## la empresa del jugador (HU-64, HU-75), y siguen las posiciones que calcula el gestor Fleet.
##
## RivalTaxiView usa el mismo dibujo con los taxis rivales, cada uno del color de su empresa.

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
	return GoldShop.paint_color()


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
		var logo: String = _logo(index)
		StreetArt.draw_car(self, _body_color(index), StreetArt.DEFAULT_SHAPE, logo.is_empty(), logo)
	draw_set_transform(Vector2.ZERO)


## Letra en el techo del taxi index; los de la flotilla del jugador no llevan.
func _logo(_index: int) -> String:
	return ""
