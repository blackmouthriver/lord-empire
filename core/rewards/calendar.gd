class_name Calendar
extends RefCounted
## Días del calendario del jugador, sin leer el reloj: recibe la hora y la zona horaria.

const DAY_S: float = 86400.0


## Número de día local (días desde 1970 en la zona del jugador) para la hora Unix unix.
static func local_day(unix: float, utc_offset_s: float) -> int:
	return int(floorf((unix + utc_offset_s) / DAY_S))
