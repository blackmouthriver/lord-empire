class_name RivalTaxiView
extends DriverTaxiView
## Taxis de Grupo Salgado (HU-23): mismo dibujo que los conductores, en morado, siguiendo las
## posiciones del gestor Rivals. Arte de relleno.

const RIVAL_COLOR: Color = Color(0.55, 0.2, 0.75)


func _ready() -> void:
	EventBus.rival_taxis_changed.connect(func(_count_now: int) -> void: _sync())
	_sync()


func _count() -> int:
	return Rivals.taxi_count()


func _position_of(index: int) -> Vector2:
	return Rivals.taxi_position(index)


func _body_color() -> Color:
	return RIVAL_COLOR
