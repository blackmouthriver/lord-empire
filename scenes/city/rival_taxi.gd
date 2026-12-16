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


## Inicial de la empresa en el techo, para distinguir a los rivales de un vistazo (HU-75).
func _logo(index: int) -> String:
	if index < 0 or index >= GameState.rival_taxis.size():
		return ""
	var rival: RivalCompany = Rivals.company(GameState.rival_taxis[index].company)
	return rival.id.left(1).to_upper() if rival != null else ""
