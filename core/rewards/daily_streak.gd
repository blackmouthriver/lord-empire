class_name DailyStreak
extends RefCounted
## Racha de la recompensa diaria (HU-25): un premio por día de calendario, en un ciclo de
## varios días. Saltarse un día reinicia la racha. Si el reloj retrocede, no se entrega nada.

## Si se puede reclamar hoy.
enum Check { OK, ALREADY_CLAIMED, CLOCK_BACK }

## Último día reclamado (Calendar.local_day); -1 si nunca.
var last_day: int = -1
## Día de la racha del último premio (1 a cycle_days); 0 si nunca.
var streak: int = 0


func _init(p_last_day: int = -1, p_streak: int = 0) -> void:
	last_day = p_last_day
	streak = maxi(p_streak, 0)


## Si se puede reclamar el día today.
func check(today: int) -> Check:
	if last_day < 0 or today > last_day:
		return Check.OK
	return Check.ALREADY_CLAIMED if today == last_day else Check.CLOCK_BACK


## Día de la racha (1 a cycle_days) que tocaría reclamar el día today.
func next_day(today: int, cycle_days: int) -> int:
	var cycle: int = maxi(cycle_days, 1)
	if last_day >= 0 and today == last_day + 1:
		return streak % cycle + 1
	if last_day >= 0 and today == last_day:
		return clampi(streak, 1, cycle)
	return 1


## Reclama el día today. Devuelve el día de la racha entregado, o 0 si no se pudo.
func claim(today: int, cycle_days: int) -> int:
	if check(today) != Check.OK:
		return 0
	streak = next_day(today, cycle_days)
	last_day = today
	return streak
