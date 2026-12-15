class_name RivalScore
extends RefCounted
## Marcador del día de juego (HU-23): viajes de la empresa del jugador (él y sus conductores)
## contra los de la empresa rival. Al terminar el día empieza en cero.

## Quién va ganando el día.
enum Leader { TIED, PLAYER, RIVAL }

## Duración de un día de juego en segundos.
var day_s: float
## Segundos que lleva el día actual.
var elapsed_s: float = 0.0
var player_trips: int = 0
var rival_trips: int = 0


func _init(p_day_s: float) -> void:
	day_s = maxf(p_day_s, 1.0)


## Avanza seconds de juego. true si terminó el día y el marcador volvió a cero.
func advance(seconds: float) -> bool:
	elapsed_s += maxf(seconds, 0.0)
	if elapsed_s < day_s:
		return false
	elapsed_s = fmod(elapsed_s, day_s)
	player_trips = 0
	rival_trips = 0
	return true


## Suma un viaje de la empresa del jugador.
func add_player_trip() -> void:
	player_trips += 1


## Suma un viaje del rival.
func add_rival_trip() -> void:
	rival_trips += 1


## Quién lleva más viajes hoy.
func leader() -> Leader:
	if player_trips == rival_trips:
		return Leader.TIED
	return Leader.PLAYER if player_trips > rival_trips else Leader.RIVAL


## Carga un marcador guardado. Ajusta valores fuera de rango (negativos o día ya pasado).
func restore(p_elapsed_s: float, p_player_trips: int, p_rival_trips: int) -> void:
	elapsed_s = clampf(p_elapsed_s, 0.0, day_s)
	player_trips = maxi(p_player_trips, 0)
	rival_trips = maxi(p_rival_trips, 0)
	if elapsed_s >= day_s:
		advance(0.0)
