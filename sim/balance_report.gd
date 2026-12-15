class_name BalanceReport
extends RefCounted
## Resultado de la simulación de balance: dinero por día, primera contratación y más.

## Dinero al terminar cada día.
var money_by_day: Array[float] = []
## Minutos de juego activo hasta contratar al primer conductor; -1 si nunca.
var first_hire_minutes: float = -1.0
## Día (desde 1) de la primera contratación; 0 si nunca.
var first_hire_day: int = 0
## Minutos de juego activo hasta comprar el taxi propio (HU-19); -1 si nunca.
var own_taxi_minutes: float = -1.0
## Lo que se pagó de renta del taxi alquilado y de reparaciones.
var rent_paid: float = 0.0
var repairs: int = 0
## Renta pagada por la vivienda (HU-21).
var home_rent_paid: float = 0.0
var max_money: float = 0.0
var player_trips: int = 0
var driver_trips: int = 0
var refuels: int = 0
var driver_quits: int = 0
## Más conductores trabajando a la vez (HU-22).
var max_drivers: int = 0
## Viajes de Grupo Salgado y más taxis del rival a la vez (HU-23).
var rival_trips: int = 0
var max_rival_taxis: int = 0
var active_minutes: float = 0.0
## Minutos de juego activo con lluvia (HU-24).
var rain_minutes: float = 0.0


## true si la primera contratación cae entre min_minutes y max_minutes de juego activo.
func is_first_hire_within(min_minutes: float, max_minutes: float) -> bool:
	return first_hire_minutes >= min_minutes and first_hire_minutes <= max_minutes


## Resumen en Markdown para el CI y para revisar a mano.
func to_markdown() -> String:
	var lines: PackedStringArray = [
		"# Simulación de balance",
		"",
		"| Medida | Valor |",
		"| --- | --- |",
		"| Taxi propio | %s |" % _own_text(),
		"| Primera contratación | %s |" % _hire_text(),
		"| Renta pagada | $%s |" % _money(rent_paid),
		"| Reparaciones | %d |" % repairs,
		"| Renta de vivienda pagada | $%s |" % _money(home_rent_paid),
		"| Dinero máximo | $%s |" % _money(max_money),
		"| Minutos de juego activo | %.0f |" % active_minutes,
		"| Minutos con lluvia | %.0f |" % rain_minutes,
		"| Viajes del jugador | %d |" % player_trips,
		"| Veces que tanqueó | %d |" % refuels,
		"| Conductores a la vez (máximo) | %d |" % max_drivers,
		"| Viajes de conductores | %d |" % driver_trips,
		"| Renuncias de conductores | %d |" % driver_quits,
		"| Viajes de Grupo Salgado | %d |" % rival_trips,
		"| Taxis del rival (máximo) | %d |" % max_rival_taxis,
		"",
		"| Día | Dinero al final |",
		"| --- | --- |",
	]
	for i: int in money_by_day.size():
		lines.append("| %d | $%s |" % [i + 1, _money(money_by_day[i])])
	return "\n".join(lines) + "\n"


func _own_text() -> String:
	if own_taxi_minutes < 0.0:
		return "nunca"
	return "minuto %.1f de juego activo" % own_taxi_minutes


func _hire_text() -> String:
	if first_hire_day == 0:
		return "nunca"
	return "minuto %.1f de juego activo (día %d)" % [first_hire_minutes, first_hire_day]


func _money(value: float) -> String:
	return BigNumber.from_float(value).to_short_string()
