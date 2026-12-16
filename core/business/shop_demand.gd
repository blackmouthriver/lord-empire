class_name ShopDemand
extends RefCounted
## Demanda de un negocio (HU-80): cuánto se vende según el barrio (propio, rival o libre), los
## negocios de la competencia en el mismo barrio (pesan más con precio alto), la hora del día
## (cada negocio tiene sus horas pico) y las noticias (una marcha en el barrio baja las ventas).
## Es un multiplicador del ingreso; 1 = normal.

enum Turf { FREE, PLAYER, RIVAL }

## Factor por dueño del barrio, en el orden de Turf.
var turf_factors: Array[float] = [1.0, 1.2, 0.8]
## Cuánto baja por cada negocio rival en el barrio, con precio normal.
var competitor_penalty: float = 0.15
## Sensibilidad a la competencia por precio (bajo, normal, alto).
var price_sensitivity: Array[float] = [0.5, 1.0, 2.0]
## Lo mínimo que deja la competencia.
var min_competition: float = 0.5
## Factor durante las horas pico y fuera de ellas.
var peak_factor: float = 1.35
var off_peak_factor: float = 0.85
## Horas pico de cada tipo: nombre -> [desde, hasta) en horas del día.
var peaks: Dictionary[String, Vector2] = {}
## Factor con una marcha u operativo en el barrio.
var protest_factor: float = 0.6


## Arma las reglas desde [businesses.demand]; null si algo no tiene sentido.
static func from_dict(data: Dictionary) -> ShopDemand:
	var demand: ShopDemand = ShopDemand.new()
	var numbers: Dictionary[String, float] = (
		SaveFields
		. numbers(
			data,
			[
				"competitor_penalty",
				"min_competition",
				"peak_factor",
				"off_peak_factor",
				"protest_factor",
			]
		)
	)
	var turf: Array[float] = _floats(data.get("turf_factors"), Turf.size())
	var sensitivity: Array[float] = _floats(data.get("price_sensitivity"), 3)
	if numbers.size() < 5 or turf.is_empty() or sensitivity.is_empty():
		return null
	demand.competitor_penalty = numbers["competitor_penalty"]
	demand.min_competition = numbers["min_competition"]
	demand.peak_factor = numbers["peak_factor"]
	demand.off_peak_factor = numbers["off_peak_factor"]
	demand.protest_factor = numbers["protest_factor"]
	demand.turf_factors = turf
	demand.price_sensitivity = sensitivity
	if not demand._read_peaks(data.get("peaks")):
		return null
	return demand if demand.is_valid() else null


## true si los números tienen sentido.
func is_valid() -> bool:
	var positive: bool = peak_factor > 0.0 and off_peak_factor > 0.0 and protest_factor > 0.0
	var competition: bool = competitor_penalty >= 0.0 and min_competition > 0.0
	return positive and competition and min_competition <= 1.0


## Factor del barrio según su dueño.
func turf_factor(turf: Turf) -> float:
	return turf_factors[turf]


## Factor de la competencia: competitors negocios rivales en el barrio con el precio price
## (0 bajo, 1 normal, 2 alto).
func competition_factor(competitors: int, price: int) -> float:
	var sensitivity: float = price_sensitivity[clampi(price, 0, price_sensitivity.size() - 1)]
	var factor: float = 1.0 - competitor_penalty * sensitivity * maxi(competitors, 0)
	return clampf(factor, min_competition, 1.0)


## Factor de la hora hour (0 a 24) para un negocio con horas pico peak; sin horas pico
## (o desconocidas) es 1.
func hour_factor(peak: String, hour: float) -> float:
	if not peaks.has(peak):
		return 1.0
	var window: Vector2 = peaks[peak]
	var at: float = fposmod(hour, 24.0)
	var inside: bool = at >= window.x and at < window.y
	if window.x > window.y:
		inside = at >= window.x or at < window.y
	return peak_factor if inside else off_peak_factor


## Factor promedio de un día entero (para el trabajo offline).
func day_factor(peak: String) -> float:
	if not peaks.has(peak):
		return 1.0
	var window: Vector2 = peaks[peak]
	var hours: float = fposmod(window.y - window.x, 24.0)
	return (peak_factor * hours + off_peak_factor * (24.0 - hours)) / 24.0


## Factor de las noticias del barrio.
func news_factor(protest: bool) -> float:
	return protest_factor if protest else 1.0


## Todo junto: barrio × competencia × hora × noticias.
func factor(turf: Turf, competitors: int, price: int, hour_part: float, protest: bool) -> float:
	return (
		turf_factor(turf)
		* competition_factor(competitors, price)
		* hour_part
		* news_factor(protest)
	)


func _read_peaks(raw: Variant) -> bool:
	if not raw is Dictionary:
		return false
	for key: Variant in raw:
		var hours: Array[float] = _floats((raw as Dictionary)[key], 2)
		if hours.is_empty() or hours[0] < 0.0 or hours[1] > 24.0 or hours[0] == hours[1]:
			return false
		peaks[str(key)] = Vector2(hours[0], hours[1])
	return true


## Lista de exactamente count números positivos o cero; vacía si no calza.
static func _floats(raw: Variant, count: int) -> Array[float]:
	var result: Array[float] = []
	if not raw is Array or (raw as Array).size() != count:
		return result
	for value: Variant in raw:
		if not SaveFields.is_number(value) or float(value) < 0.0:
			return [] as Array[float]
		result.append(float(value))
	return result
