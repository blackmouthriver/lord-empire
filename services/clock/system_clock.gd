class_name SystemClock
extends GameClock
## Reloj real: la hora del sistema operativo.


func now_unix() -> float:
	return Time.get_unix_time_from_system()
