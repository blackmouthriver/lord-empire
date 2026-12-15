class_name GameClock
extends RefCounted
## Interfaz del reloj del juego. El núcleo nunca lee la hora directo: la recibe de aquí.


## Segundos desde 1970 (hora Unix) según este reloj.
func now_unix() -> float:
	push_error("GameClock.now_unix() debe implementarse en una subclase.")
	return 0.0


## Segundos que la hora local va adelante de UTC (negativo en América). Sirve para que el día
## del juego (recompensa diaria, retos) cambie a medianoche del jugador.
func utc_offset_s() -> float:
	return 0.0
