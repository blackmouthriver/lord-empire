class_name RivalScore
extends RefCounted
## Marcador del día de juego (HU-23, HU-55): viajes de la empresa del jugador (él y sus
## conductores) contra los de cada empresa rival. Se compara contra el rival que más lleva.
## Al terminar el día empieza en cero.

## Quién va ganando el día.
enum Leader { TIED, PLAYER, RIVAL }

## Duración de un día de juego en segundos.
var day_s: float
## Segundos que lleva el día actual.
var elapsed_s: float = 0.0
var player_trips: int = 0
## Viajes del rival que más lleva hoy.
var rival_trips: int = 0
## Viajes de hoy de cada empresa rival.
var company_trips: PackedInt32Array = PackedInt32Array()


func _init(p_day_s: float, p_rival_count: int = 1) -> void:
	day_s = maxf(p_day_s, 1.0)
	company_trips.resize(maxi(p_rival_count, 1))
	company_trips.fill(0)


## Avanza seconds de juego. true si terminó el día y el marcador volvió a cero.
func advance(seconds: float) -> bool:
	elapsed_s += maxf(seconds, 0.0)
	if elapsed_s < day_s:
		return false
	elapsed_s = fmod(elapsed_s, day_s)
	player_trips = 0
	rival_trips = 0
	company_trips.fill(0)
	return true


## Suma un viaje de la empresa del jugador.
func add_player_trip() -> void:
	player_trips += 1


## Suma un viaje de la empresa rival k.
func add_rival_trip(rival: int = 0) -> void:
	if rival < 0 or rival >= company_trips.size():
		return
	company_trips[rival] += 1
	rival_trips = maxi(rival_trips, company_trips[rival])


## Quién lleva más viajes hoy: el jugador contra el rival que más lleva.
func leader() -> Leader:
	if player_trips == rival_trips:
		return Leader.TIED
	return Leader.PLAYER if player_trips > rival_trips else Leader.RIVAL


## Carga un marcador guardado. Ajusta valores fuera de rango (negativos o día ya pasado).
## companies trae los viajes de cada rival; si no calza (guardados de antes de HU-55), el
## primer rival se queda con p_rival_trips.
func restore(
	p_elapsed_s: float,
	p_player_trips: int,
	p_rival_trips: int,
	companies: PackedInt32Array = PackedInt32Array()
) -> void:
	elapsed_s = clampf(p_elapsed_s, 0.0, day_s)
	player_trips = maxi(p_player_trips, 0)
	company_trips.fill(0)
	if companies.size() == company_trips.size():
		for index: int in companies.size():
			company_trips[index] = maxi(companies[index], 0)
	else:
		company_trips[0] = maxi(p_rival_trips, 0)
	rival_trips = 0
	for trips: int in company_trips:
		rival_trips = maxi(rival_trips, trips)
	if elapsed_s >= day_s:
		advance(0.0)
