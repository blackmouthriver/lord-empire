class_name RetentionDuel
extends RefCounted
## Duelo del capítulo 3 (HU-43): retener al equipo. Mientras dura, cada cierto tiempo Salgado le
## ofrece más sueldo a un conductor; el jugador tiene unos segundos para igualar la oferta. Si
## se le van más conductores de los permitidos, pierde; si aguanta hasta el final, gana.

enum Result { RUNNING, WON, LOST }
## Qué pasó en un avance: nada, llegó una oferta nueva o una oferta venció sin respuesta.
enum Step { NONE, NEW_OFFER, OFFER_EXPIRED }

var duration_s: float = 0.0
var elapsed_s: float = 0.0
var offer_every_s: float = 0.0
var offer_window_s: float = 0.0
var max_lost: int = 0
var offer_active: bool = false
var offer_left_s: float = 0.0
var next_offer_s: float = 0.0
var lost: int = 0
var kept: int = 0


func _init(
	p_duration_s: float, p_offer_every_s: float, p_offer_window_s: float, p_max_lost: int
) -> void:
	duration_s = maxf(p_duration_s, 0.0)
	offer_every_s = maxf(p_offer_every_s, 1.0)
	offer_window_s = maxf(p_offer_window_s, 1.0)
	max_lost = maxi(p_max_lost, 0)
	next_offer_s = offer_every_s


## Lo que cuesta igualar la oferta: hours horas del salario del conductor.
static func counter_cost(salary_per_hour: float, hours: float) -> float:
	return maxf(salary_per_hour, 0.0) * maxf(hours, 0.0)


## Pasa seconds de juego: corre el tiempo de la oferta abierta o trae la siguiente.
func advance(seconds: float) -> Step:
	if result() != Result.RUNNING:
		return Step.NONE
	var step_s: float = maxf(seconds, 0.0)
	elapsed_s = minf(elapsed_s + step_s, duration_s)
	if offer_active:
		offer_left_s -= step_s
		if offer_left_s <= 0.0:
			offer_active = false
			lost += 1
			return Step.OFFER_EXPIRED
		return Step.NONE
	next_offer_s -= step_s
	if next_offer_s <= 0.0 and elapsed_s < duration_s:
		offer_active = true
		offer_left_s = offer_window_s
		next_offer_s = offer_every_s
		return Step.NEW_OFFER
	return Step.NONE


## Se igualó la oferta abierta: el conductor se queda. false si no había oferta.
func keep() -> bool:
	if not offer_active or result() != Result.RUNNING:
		return false
	offer_active = false
	kept += 1
	return true


## Se cerró la oferta abierta sin que nadie se fuera (por ejemplo, ya no hay a quién ofrecer).
func cancel_offer() -> void:
	offer_active = false


## Segundos que faltan del duelo.
func remaining() -> float:
	return maxf(duration_s - elapsed_s, 0.0)


## LOST si se fueron más de max_lost; WON al terminar el tiempo sin oferta abierta.
func result() -> Result:
	if lost > max_lost:
		return Result.LOST
	if elapsed_s >= duration_s and not offer_active:
		return Result.WON
	return Result.RUNNING
