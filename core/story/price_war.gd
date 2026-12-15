class_name PriceWar
extends RefCounted
## Guerra de precios contra Salgado (HU-33): durante duration_s segundos de juego se cuentan
## los viajes de la empresa del jugador (él y sus conductores) y los del Grupo Salgado. Gana el
## jugador si al terminar hizo más viajes.

enum Result { RUNNING, WON, LOST }

var duration_s: float = 0.0
var elapsed_s: float = 0.0
var player_trips: int = 0
var rival_trips: int = 0


func _init(p_duration_s: float) -> void:
	duration_s = maxf(p_duration_s, 0.0)


## Viajes nuevos del rival entre dos marcadores del día: si el marcador volvió a cero (empezó
## otro día), cuentan todos los del marcador nuevo.
static func rival_delta(previous: int, current: int) -> int:
	return current - previous if current >= previous else maxi(current, 0)


## Suma viajes de la empresa del jugador.
func add_player(count: int) -> void:
	if result() == Result.RUNNING:
		player_trips += maxi(count, 0)


## Suma viajes de Salgado.
func add_rival(count: int) -> void:
	if result() == Result.RUNNING:
		rival_trips += maxi(count, 0)


## Pasa seconds de juego y devuelve cómo va.
func advance(seconds: float) -> Result:
	elapsed_s = minf(elapsed_s + maxf(seconds, 0.0), duration_s)
	return result()


## Segundos que faltan.
func remaining() -> float:
	return maxf(duration_s - elapsed_s, 0.0)


## RUNNING mientras dura; al terminar, WON si el jugador hizo más viajes que Salgado.
func result() -> Result:
	if elapsed_s < duration_s:
		return Result.RUNNING
	return Result.WON if player_trips > rival_trips else Result.LOST
