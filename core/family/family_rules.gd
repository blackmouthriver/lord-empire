class_name FamilyRules
extends RefCounted
## Reglas de la familia de Mateo (HU-41): doña Rosa da un bono de experiencia por un rato si
## se la visita (una vez por día de juego); Valeria, la contadora, baja los salarios; el primo
## Toño abarata las reparaciones mientras no haya taller propio.


## Día de juego que corresponde a game_time_s con días de day_s segundos.
static func day_of(game_time_s: float, day_s: float) -> int:
	return floori(maxf(game_time_s, 0.0) / maxf(day_s, 1.0))


## true si hoy todavía no se visitó a doña Rosa.
static func can_visit(last_visit_day: int, today: int) -> bool:
	return today > last_visit_day


## Bono de experiencia de doña Rosa: completo mientras quede tiempo del bono.
static func rosa_xp_bonus(bonus_left_s: float, bonus: float) -> float:
	return maxf(bonus, 0.0) if bonus_left_s > 0.0 else 0.0


## Descuento del primo Toño en reparaciones: solo mientras no haya taller mecánico propio.
static func tono_discount(has_mechanic: bool, discount: float) -> float:
	return 0.0 if has_mechanic else clampf(discount, 0.0, 1.0)
