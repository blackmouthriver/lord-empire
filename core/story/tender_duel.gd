class_name TenderDuel
extends RefCounted
## Duelo del capítulo 4 (HU-44): la licitación de la alcaldía por el transporte del aeropuerto.
## Durante duration_s segundos de juego se cuentan los viajes de la empresa del jugador y los de
## Salgado; al cerrar, la alcaldía suma viajes, barrios dominados y reputación de cada uno.

enum Result { RUNNING, WON, LOST }

var duration_s: float = 0.0
var elapsed_s: float = 0.0
var player_trips: int = 0
var rival_trips: int = 0


func _init(p_duration_s: float) -> void:
	duration_s = maxf(p_duration_s, 0.0)


## Puntaje de una empresa: trips viajes, districts barrios y reputation de reputación, con los
## pesos de weights ("trip", "district", "reputation").
static func score(trips: int, districts: int, reputation: int, weights: Dictionary) -> float:
	return (
		maxi(trips, 0) * float(weights.get("trip", 0.0))
		+ maxi(districts, 0) * float(weights.get("district", 0.0))
		+ maxi(reputation, 0) * float(weights.get("reputation", 0.0))
	)


## Suma viajes de la empresa del jugador mientras dura.
func add_player(count: int) -> void:
	if elapsed_s < duration_s:
		player_trips += maxi(count, 0)


## Suma viajes de Salgado mientras dura.
func add_rival(count: int) -> void:
	if elapsed_s < duration_s:
		rival_trips += maxi(count, 0)


## Pasa seconds de juego; true si la licitación ya cerró.
func advance(seconds: float) -> bool:
	elapsed_s = minf(elapsed_s + maxf(seconds, 0.0), duration_s)
	return elapsed_s >= duration_s


## Segundos que faltan.
func remaining() -> float:
	return maxf(duration_s - elapsed_s, 0.0)


## RUNNING mientras dura; al cerrar, WON si el puntaje del jugador supera al de Salgado.
func result(player_score: float, rival_score: float) -> Result:
	if elapsed_s < duration_s:
		return Result.RUNNING
	return Result.WON if player_score > rival_score else Result.LOST
