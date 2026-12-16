class_name WeatherRules
extends RefCounted
## Valores del mapa vivo (HU-24), sección "weather" de config/balance.json: hora pico, lluvia y
## cuánto cambian las calles y los pedidos.

const HOURS_PER_DAY: float = 24.0

## Semilla del clima: con el mismo día siempre llueve a la misma hora.
var seed: int = 0
## Franjas de hora pico [inicio, fin) en horas del día de juego.
var rush_hours: Array[Vector2] = []
## Multiplicador del peso de las avenidas en hora pico.
var rush_factor: float = 1.0
## Clases de calle que son avenidas (las que se llenan en hora pico): motorway, trunk, primary…
var avenue_kinds: Array[String] = []
## Probabilidad de que llueva un día y duración del aguacero en horas.
var rain_chance: float = 0.0
var rain_min_hours: float = 0.0
var rain_max_hours: float = 0.0
## Horas de aviso antes de que empiece a llover.
var rain_warning_hours: float = 0.0
## Multiplicador del peso de todas las calles con lluvia.
var rain_factor: float = 1.0
## Con lluvia: intervalo entre pedidos (menos de 1 = más pedidos), pago y tiempo límite.
var rain_spawn_factor: float = 1.0
var rain_pay_factor: float = 1.0
var rain_time_factor: float = 1.0


## Lee las reglas desde config; null si falta un dato o no tiene sentido.
static func from_dict(data: Dictionary) -> WeatherRules:
	var keys: Array[String] = [
		"seed",
		"rush_factor",
		"rain_chance",
		"rain_min_hours",
		"rain_max_hours",
		"rain_warning_hours",
		"rain_factor",
		"rain_spawn_factor",
		"rain_pay_factor",
		"rain_time_factor",
	]
	for key: String in keys:
		if not (data.get(key) is float or data.get(key) is int):
			return null
	var rules: WeatherRules = WeatherRules.new()
	var seed_value: float = data["seed"]
	rules.seed = int(seed_value)
	rules.rush_factor = data["rush_factor"]
	rules.rain_chance = data["rain_chance"]
	rules.rain_min_hours = data["rain_min_hours"]
	rules.rain_max_hours = data["rain_max_hours"]
	rules.rain_warning_hours = data["rain_warning_hours"]
	rules.rain_factor = data["rain_factor"]
	rules.rain_spawn_factor = data["rain_spawn_factor"]
	rules.rain_pay_factor = data["rain_pay_factor"]
	rules.rain_time_factor = data["rain_time_factor"]
	if not rules._read_lists(data):
		return null
	return rules if rules.is_valid() else null


## true si los números tienen sentido (factores positivos, horas dentro del día).
func is_valid() -> bool:
	var factors: Array[float] = [
		rush_factor, rain_factor, rain_spawn_factor, rain_pay_factor, rain_time_factor
	]
	for factor: float in factors:
		if factor <= 0.0:
			return false
	if rain_chance < 0.0 or rain_chance > 1.0 or rain_warning_hours < 0.0:
		return false
	return rain_min_hours > 0.0 and rain_max_hours >= rain_min_hours


## true si una calle de esa clase es avenida (se llena en hora pico).
func is_avenue_street(kind: String) -> bool:
	return kind in avenue_kinds


## true si hour cae en una franja de hora pico.
func is_rush_hour(hour: float) -> bool:
	for band: Vector2 in rush_hours:
		if hour >= band.x and hour < band.y:
			return true
	return false


func _read_lists(data: Dictionary) -> bool:
	var bands: Variant = data.get("rush_hours")
	var kinds: Variant = data.get("avenue_kinds")
	if not bands is Array or not kinds is Array:
		return false
	var band_list: Array = bands
	for band: Variant in band_list:
		if not band is Array or (band as Array).size() != 2:
			return false
		var pair: Array = band
		if not (pair[0] is float or pair[0] is int) or not (pair[1] is float or pair[1] is int):
			return false
		var start: float = pair[0]
		var end: float = pair[1]
		if start < 0.0 or end > HOURS_PER_DAY or end <= start:
			return false
		rush_hours.append(Vector2(start, end))
	for kind: Variant in kinds:
		if not kind is String:
			return false
		avenue_kinds.append(kind)
	return true
