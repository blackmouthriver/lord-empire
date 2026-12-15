class_name WeatherState
extends RefCounted
## Cómo está la ciudad en un momento del juego (HU-24): hora, lluvia, hora pico y aviso.
##
## Se calcula siempre desde el tiempo de juego y la semilla (WeatherState.at), así el clima no
## se guarda ni se puede forzar editando el guardado.

## Número de día de juego (desde 0) y hora del día (0 a 24).
var day: int = 0
var hour: float = 0.0
var raining: bool = false
var rush: bool = false
## true si va a llover dentro de las horas de aviso.
var rain_soon: bool = false


## Estado en game_time_s segundos de juego, con días de day_s segundos.
static func at(game_time_s: float, day_s: float, rules: WeatherRules) -> WeatherState:
	var state: WeatherState = WeatherState.new()
	var safe_day_s: float = maxf(day_s, 1.0)
	var time: float = maxf(game_time_s, 0.0)
	state.day = int(floorf(time / safe_day_s))
	state.hour = fmod(time, safe_day_s) / safe_day_s * WeatherRules.HOURS_PER_DAY
	var rain: Vector2 = rain_for_day(state.day, rules)
	state.raining = rain.y > rain.x and state.hour >= rain.x and state.hour < rain.y
	var warn_from: float = rain.x - rules.rain_warning_hours
	state.rain_soon = rain.y > rain.x and state.hour >= warn_from and state.hour < rain.x
	state.rush = rules.is_rush_hour(state.hour)
	return state


## Aguacero del día day: Vector2(hora de inicio, hora de fin); (0, 0) si ese día no llueve.
## Siempre da lo mismo para el mismo día y la misma semilla.
static func rain_for_day(day: int, rules: WeatherRules) -> Vector2:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([rules.seed, day])
	if rng.randf_range(0.0, 1.0) >= rules.rain_chance:
		return Vector2.ZERO
	var length: float = rng.randf_range(rules.rain_min_hours, rules.rain_max_hours)
	var start: float = rng.randf_range(0.0, WeatherRules.HOURS_PER_DAY - length)
	return Vector2(start, start + length)


## Multiplicador del peso de una calle entre las celdas from_cell y to_cell: lluvia en todas
## y hora pico solo en las avenidas (la calle entera está sobre la avenida).
func street_factor(from_cell: Vector2i, to_cell: Vector2i, rules: WeatherRules) -> float:
	var factor: float = rules.rain_factor if raining else 1.0
	if rush and rules.is_avenue_street(from_cell, to_cell):
		factor *= rules.rush_factor
	return factor


## Cómo cambian los pedidos ahora: intervalo, pago y tiempo límite.
func order_conditions(rules: WeatherRules) -> OrderConditions:
	if not raining:
		return OrderConditions.new()
	return OrderConditions.new(
		rules.rain_spawn_factor, rules.rain_pay_factor, rules.rain_time_factor
	)


## true si cambió algo que mueve los pesos de las calles o los pedidos.
func differs_from(other: WeatherState) -> bool:
	return other == null or raining != other.raining or rush != other.rush
