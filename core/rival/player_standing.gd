class_name PlayerStanding
extends RefCounted
## El jugador también puede perder la ciudad (HU-78): si una empresa rival tiene al menos
## dominance de la ciudad durante defeat_days días seguidos, lo sacan. Cuenta los días en
## peligro y cuántas veces lo han sacado.

## Días seguidos con un rival dominando.
var danger_days: int = 0
## Veces que el jugador perdió la ciudad.
var losses: int = 0


## Cierra un día. in_race: el jugador ya tiene empresa y los rivales están en la calle.
## top_share: la parte del rival más grande. Devuelve true si con este día pierde la ciudad
## (y vuelve a contar desde cero).
func end_day(in_race: bool, top_share: float, dominance: float, defeat_days: int) -> bool:
	if not in_race or top_share < dominance:
		danger_days = 0
		return false
	danger_days += 1
	if danger_days < maxi(defeat_days, 1):
		return false
	danger_days = 0
	losses += 1
	return true


## true si está en peligro: algún día seguido con un rival dominando.
func in_danger() -> bool:
	return danger_days > 0


## Días que le quedan antes de perder la ciudad.
func days_left(defeat_days: int) -> int:
	return maxi(maxi(defeat_days, 1) - danger_days, 0)


## Diccionario para guardar.
func to_dict() -> Dictionary:
	return {"danger_days": danger_days, "losses": losses}


## Lee lo guardado; null si está mal formado.
static func from_dict(data: Dictionary) -> PlayerStanding:
	var days: Variant = data.get("danger_days")
	var lost: Variant = data.get("losses")
	if not SaveFields.is_number(days) or not SaveFields.is_number(lost):
		return null
	if float(days) < 0.0 or float(lost) < 0.0:
		return null
	var standing: PlayerStanding = PlayerStanding.new()
	standing.danger_days = int(days)
	standing.losses = int(lost)
	return standing
