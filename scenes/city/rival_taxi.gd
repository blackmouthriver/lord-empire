class_name RivalTaxiView
extends DriverTaxiView
## Taxis de las empresas rivales (HU-23, HU-55): mismo dibujo que los conductores, del color
## de su empresa, siguiendo las posiciones del gestor Rivals. Arte de relleno.


func _ready() -> void:
	EventBus.rival_taxis_changed.connect(func(_count_now: int) -> void: _sync())
	_sync()


func _count() -> int:
	return Rivals.taxi_count()


func _position_of(index: int) -> Vector2:
	return Rivals.taxi_position(index)


func _body_color(index: int) -> Color:
	return Rivals.taxi_color(index)
