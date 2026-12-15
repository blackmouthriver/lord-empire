class_name TickAccumulator
extends RefCounted
## Convierte el tiempo de cada cuadro en ticks fijos (por ejemplo, 10 por segundo).
##
## Así la economía avanza igual a 30, 60 o 90 cuadros por segundo. Si un cuadro tarda
## muchísimo (el celular se pausó), corre como máximo max_ticks_per_frame y descarta el resto:
## ese tiempo largo se calcula después como ganancia offline.

var _tick_s: float
var _max_ticks: int
var _pending_s: float = 0.0


func _init(ticks_per_second: int, max_ticks_per_frame: int) -> void:
	_tick_s = 1.0 / ticks_per_second
	_max_ticks = max_ticks_per_frame


## Duración de un tick en segundos.
func tick_seconds() -> float:
	return _tick_s


## Suma el tiempo de un cuadro y devuelve cuántos ticks hay que correr ahora.
func add(delta: float) -> int:
	# Un margen mínimo evita perder un tick por errores de redondeo del float.
	_pending_s += delta + 0.000001
	var ticks: int = floori(_pending_s / _tick_s)
	if ticks > _max_ticks:
		_pending_s = 0.0
		return _max_ticks
	_pending_s -= ticks * _tick_s
	return ticks
