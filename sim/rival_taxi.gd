class_name RivalTaxi
extends RefCounted
## Un taxi de la empresa rival en la partida (HU-23): su DriverAgent y por dónde va para
## dibujarlo en el mapa.

var agent: DriverAgent
## Recorrido del viaje en curso para dibujar el taxi; null si está quieto.
var walker: RouteWalker = null
## Dónde está quieto cuando no tiene viaje.
var rest_position: Vector2 = Vector2.ZERO


func _init(p_agent: DriverAgent) -> void:
	agent = p_agent
