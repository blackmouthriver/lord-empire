class_name ServiceRating
extends RefCounted
## Calificación del servicio (HU-58): de 1 a 5 estrellas según cómo fue el viaje, cuánto sube o
## baja la reputación y qué comentario deja el pasajero.

enum Issue { NONE, OUT_OF_FUEL, LATE_PICKUP, LATE, UNCOMFORTABLE }

const MIN_STARS: int = 1
const MAX_STARS: int = 5

var stars: int = MAX_STARS
## El problema principal del viaje (el que da el comentario).
var issue: Issue = Issue.NONE


## Califica un viaje. settings es la sección [service]: late_stars, late_pickup_stars y
## uncomfortable_stars son las estrellas que se restan; comfort < min_comfort es incómodo.
## Quedarse sin gasolina con el pasajero a bordo siempre es 1 estrella.
static func rate(
	on_time: bool, late_pickup: bool, out_of_fuel: bool, comfort: int, settings: Dictionary
) -> ServiceRating:
	var result: ServiceRating = ServiceRating.new()
	if out_of_fuel:
		result.stars = MIN_STARS
		result.issue = Issue.OUT_OF_FUEL
		return result
	var uncomfortable: bool = comfort < int(settings.get("min_comfort", 1))
	var stars_left: int = MAX_STARS
	stars_left -= int(settings.get("uncomfortable_stars", 1)) if uncomfortable else 0
	stars_left -= int(settings.get("late_pickup_stars", 1)) if late_pickup else 0
	stars_left -= int(settings.get("late_stars", 2)) if not on_time else 0
	result.stars = clampi(stars_left, MIN_STARS, MAX_STARS)
	if late_pickup:
		result.issue = Issue.LATE_PICKUP
	elif not on_time:
		result.issue = Issue.LATE
	elif uncomfortable:
		result.issue = Issue.UNCOMFORTABLE
	return result


## Cambio de reputación: el de reputation_by_stars (índice = estrellas - 1); quedarse sin
## gasolina o recoger tarde siempre la baja al menos 1.
func reputation_delta(reputation_by_stars: Array) -> int:
	var index: int = clampi(stars - 1, 0, reputation_by_stars.size() - 1)
	var delta: int = int(reputation_by_stars[index]) if not reputation_by_stars.is_empty() else 0
	if issue == Issue.OUT_OF_FUEL or issue == Issue.LATE_PICKUP:
		delta = mini(delta, -1)
	return delta


## Clave del comentario del pasajero: por el problema, o por las estrellas si no hubo.
func comment_key() -> String:
	if issue != Issue.NONE:
		return "SERVICE_COMMENT_" + Issue.keys()[issue]
	return "SERVICE_COMMENT_STARS_%d" % stars


## Promedio de total estrellas en count viajes (0 si no hay).
static func average(total: int, count: int) -> float:
	return float(total) / count if count > 0 else 0.0
