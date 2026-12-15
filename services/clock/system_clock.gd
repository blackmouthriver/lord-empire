class_name SystemClock
extends GameClock
## Reloj real: la hora del sistema operativo.


func now_unix() -> float:
	return Time.get_unix_time_from_system()


func utc_offset_s() -> float:
	var zone: Dictionary = Time.get_time_zone_from_system()
	var bias_minutes: int = zone.get("bias", 0)
	return bias_minutes * 60.0
