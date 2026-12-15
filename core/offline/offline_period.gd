class_name OfflinePeriod
extends RefCounted
## Tiempo fuera del juego que se paga como ganancias offline (HU-12).
##
## Si la hora del celular retrocedió desde el último guardado no se paga nada: así cambiar la
## hora hacia atrás y luego hacia adelante no regala dinero.

## Segundos que se pagan (0 si la hora retrocedió).
var seconds: float = 0.0
## true si la hora actual es anterior a la del guardado.
var clock_rewound: bool = false


## Periodo pagable entre left_at (cuando se salió) y now, con tope max_seconds.
static func between(left_at: float, now: float, max_seconds: float) -> OfflinePeriod:
	var period: OfflinePeriod = OfflinePeriod.new()
	if now < left_at:
		period.clock_rewound = true
		return period
	period.seconds = minf(now - left_at, maxf(max_seconds, 0.0))
	return period


## true si el periodo alcanza el mínimo para calcular ganancias.
func is_at_least(min_seconds: float) -> bool:
	return seconds >= min_seconds and seconds > 0.0
