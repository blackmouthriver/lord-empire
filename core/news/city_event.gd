class_name CityEvent
extends RefCounted
## Una noticia de la ciudad que pasa un rato (HU-60): tráfico en una calle (más lenta o
## cerrada), una marcha u operativo que baja los pedidos de un barrio, o un movimiento de la
## bolsa (solo noticia, sin efecto hasta que se abra la bolsa).

enum Kind { TRAFFIC, CLOSURE, PROTEST, STOCK }

var kind: Kind = Kind.TRAFFIC
## Calle afectada (índice en CityGraph.streets()) en TRAFFIC y CLOSURE; barrio en PROTEST;
## empresa de la bolsa en STOCK.
var target: int = 0
## Cambio de la acción en STOCK (porcentaje, puede ser negativo).
var change_pct: int = 0
var duration_s: float = 0.0
var elapsed_s: float = 0.0


func _init(p_kind: Kind, p_target: int, p_duration_s: float, p_change_pct: int = 0) -> void:
	kind = p_kind
	target = p_target
	duration_s = maxf(p_duration_s, 0.0)
	change_pct = p_change_pct


## Noticia nueva al azar. settings es [city_news]: weights (por tipo), durations (minutos de
## juego por tipo) y max_stock_pct. Necesita cuántas calles, barrios y empresas hay.
static func pick(
	settings: Dictionary, streets: int, districts: int, stocks: int, rng: RandomNumberGenerator
) -> CityEvent:
	var weights: Dictionary = settings.get("weights", {})
	var kinds: Array[Kind] = []
	var total: float = 0.0
	for kind_name: String in Kind.keys():
		var weight: float = maxf(float(weights.get(kind_name.to_lower(), 0.0)), 0.0)
		var targets: int = [streets, streets, districts, stocks][Kind[kind_name]]
		if weight > 0.0 and targets > 0:
			kinds.append(Kind[kind_name])
			total += weight
	if kinds.is_empty():
		return null
	var roll: float = rng.randf_range(0.0, total)
	var chosen: Kind = kinds[-1]
	for kind: Kind in kinds:
		roll -= float(weights[Kind.keys()[kind].to_lower()])
		if roll <= 0.0:
			chosen = kind
			break
	return _build(chosen, settings, [streets, streets, districts, stocks][chosen], rng)


static func _build(
	kind: Kind, settings: Dictionary, targets: int, rng: RandomNumberGenerator
) -> CityEvent:
	var durations: Dictionary = settings.get("durations_minutes", {})
	var minutes: float = maxf(float(durations.get(Kind.keys()[kind].to_lower(), 1.0)), 0.1)
	var change: int = 0
	if kind == Kind.STOCK:
		var top: int = maxi(int(settings.get("max_stock_pct", 10)), 1)
		change = rng.randi_range(1, top) * (1 if rng.randi_range(0, 1) == 0 else -1)
	return CityEvent.new(kind, rng.randi_range(0, targets - 1), minutes * 60.0, change)


## Pasa seconds de juego; true si la noticia ya terminó.
func advance(seconds: float) -> bool:
	elapsed_s = minf(elapsed_s + maxf(seconds, 0.0), duration_s)
	return elapsed_s >= duration_s


## Factor del peso de la calle street_index por esta noticia (1 si no la toca).
func street_factor(street_index: int, settings: Dictionary) -> float:
	if street_index != target:
		return 1.0
	if kind == Kind.TRAFFIC:
		return maxf(float(settings.get("traffic_factor", 1.0)), 1.0)
	if kind == Kind.CLOSURE:
		return maxf(float(settings.get("closure_factor", 1.0)), 1.0)
	return 1.0
