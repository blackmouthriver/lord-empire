class_name RivalTaxi
extends RefCounted
## Un taxi de una empresa rival en la partida (HU-23): su DriverAgent y por dónde va para
## dibujarlo en el mapa.

var agent: DriverAgent
## Recorrido del viaje en curso para dibujar el taxi; null si está quieto.
var walker: RouteWalker = null
## Dónde está quieto cuando no tiene viaje.
var rest_position: Vector2 = Vector2.ZERO
## Empresa rival a la que pertenece (HU-55): índice en Rivals.companies().
var company: int = 0


func _init(p_agent: DriverAgent) -> void:
	agent = p_agent
