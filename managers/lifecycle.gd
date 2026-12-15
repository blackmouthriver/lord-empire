extends Node
## Gestor del ciclo de vida de la app (HU-17): al pasar a segundo plano (llamada, bloqueo,
## cambio de app) pausa el juego; al volver lo reanuda, corre el límite del viaje en curso
## y paga las ganancias offline (si pasó más de [economy.offline_min_seconds]).
##
## El guardado al salir lo hace SaveGame con la misma notificación.

## Momento en que se pausó; NOT_PAUSED si el juego está corriendo.
const NOT_PAUSED: float = -1.0

var _paused_at: float = NOT_PAUSED


func _ready() -> void:
	# Debe seguir recibiendo avisos con el árbol en pausa.
	process_mode = Node.PROCESS_MODE_ALWAYS


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		pause_at(Services.clock.now_unix())
		get_tree().paused = true
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		get_tree().paused = false
		resume_at(Services.clock.now_unix())


## true si el juego está en pausa por ir a segundo plano.
func is_paused() -> bool:
	return _paused_at != NOT_PAUSED


## Anota que el juego se fue a segundo plano en el momento now.
func pause_at(now: float) -> void:
	if not is_paused():
		_paused_at = now


## Vuelve del segundo plano en el momento now. Devuelve las ganancias offline pagadas.
func resume_at(now: float) -> float:
	if not is_paused():
		return 0.0
	var left_at: float = _paused_at
	_paused_at = NOT_PAUSED
	var trip: Trip = GameState.active_trip
	if trip != null:
		trip.pause_for(now - left_at)
	return Offline.catch_up(left_at, now)
