class_name DuelRace
extends RefCounted
## La carrera de un duelo (HU-30): el taxi de Salgado llega al pasajero VIP en rival_at
## (segundos de juego). El jugador gana si lo recoge antes y lo deja a tiempo; pierde si Salgado
## llega primero, si el viaje se pierde o si llega tarde.

enum Result { RUNNING, WON, LOST }

## Id del pasajero de los pedidos VIP (así el rival y los conductores no los toman).
const VIP_ID: String = "vip"

var rival_at: float = 0.0
var picked_up: bool = false
var result: Result = Result.RUNNING


func _init(p_rival_at: float) -> void:
	rival_at = p_rival_at


## Segundos que tarda el taxi de Salgado: lo que tardaría el jugador desde donde está (por
## slack, que da ventaja) más un margen para aceptar, nunca menos de min_s.
static func rival_seconds(
	pickup_distance: int, seconds_per_unit: float, slack: float, accept_s: float, min_s: float
) -> float:
	var drive: float = maxf(pickup_distance, 0) * maxf(seconds_per_unit, 0.0) * maxf(slack, 1.0)
	return maxf(drive + maxf(accept_s, 0.0), min_s)


## Segundos que le quedan al jugador para recoger al VIP (0 si ya pasó o ya lo recogió).
func remaining(elapsed: float) -> float:
	return 0.0 if picked_up or result != Result.RUNNING else maxf(rival_at - elapsed, 0.0)


## Pasa el tiempo: si Salgado llega antes de que el jugador recoja al VIP, se pierde.
func tick(elapsed: float) -> Result:
	if result == Result.RUNNING and not picked_up and elapsed > rival_at:
		result = Result.LOST
	return result


## El jugador llegó por el VIP en elapsed.
func pick_up(elapsed: float) -> Result:
	if tick(elapsed) == Result.RUNNING:
		picked_up = true
	return result


## El jugador dejó al VIP: gana si lo había recogido y llegó a tiempo.
func deliver(on_time: bool) -> Result:
	if result == Result.RUNNING:
		result = Result.WON if picked_up and on_time else Result.LOST
	return result


## El viaje se perdió (sin gasolina, averiado o el pedido venció).
func fail() -> Result:
	if result == Result.RUNNING:
		result = Result.LOST
	return result
