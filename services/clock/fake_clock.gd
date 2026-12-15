class_name FakeClock
extends GameClock
## Reloj controlado a mano, para pruebas (por ejemplo, simular que el celular atrasa la hora).

var current_unix: float


func _init(start_unix: float = 0.0) -> void:
	current_unix = start_unix


func now_unix() -> float:
	return current_unix


func advance(seconds: float) -> void:
	current_unix += seconds
