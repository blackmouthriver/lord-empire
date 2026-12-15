class_name GameClock
extends RefCounted
## Interfaz del reloj del juego. El núcleo nunca lee la hora directo: la recibe de aquí.


## Segundos desde 1970 (hora Unix) según este reloj.
func now_unix() -> float:
	push_error("GameClock.now_unix() debe implementarse en una subclase.")
	return 0.0
