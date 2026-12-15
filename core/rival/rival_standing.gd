class_name RivalStanding
extends RefCounted
## Cómo le va a una empresa rival en la lucha por la ciudad (HU-56): cuántos días seguidos lleva
## sin ningún barrio, si ya está vencida y si el jugador la compró.

var days_without: int = 0
var defeated: bool = false
var bought: bool = false


## Cierra un día de juego. in_city: la empresa ya está en la calle; owns_district: controla al
## menos un barrio. Devuelve true si con este día queda vencida (lleva defeat_days sin barrios).
func end_day(in_city: bool, owns_district: bool, defeat_days: int) -> bool:
	if defeated or not in_city:
		return false
	if owns_district:
		days_without = 0
		return false
	days_without += 1
	defeated = days_without >= maxi(defeat_days, 1)
	return defeated


## true si ya no compite: vencida o comprada.
func is_out() -> bool:
	return defeated or bought


## Diccionario para guardar.
func to_dict() -> Dictionary:
	return {"days_without": days_without, "defeated": defeated, "bought": bought}


## Lee lo guardado; null si está mal formado.
static func from_dict(data: Dictionary) -> RivalStanding:
	var days: Variant = data.get("days_without")
	if not SaveFields.is_number(days) or float(days) < 0.0:
		return null
	if not data.get("defeated") is bool or not data.get("bought") is bool:
		return null
	var standing: RivalStanding = RivalStanding.new()
	standing.days_without = int(days)
	standing.defeated = data["defeated"]
	standing.bought = data["bought"]
	# Una empresa comprada siempre estuvo vencida.
	standing.defeated = standing.defeated or standing.bought
	return standing


## Precio de comprar una empresa vencida con taxis taxis: base más un tanto por taxi.
static func buy_cost(base: float, per_taxi: float, taxis: int) -> BigNumber:
	return BigNumber.from_float(maxf(base, 0.0) + maxf(per_taxi, 0.0) * maxi(taxis, 0))
