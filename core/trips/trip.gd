class_name Trip
extends RefCounted
## Viaje en curso: primero se va al origen a recoger al pasajero y luego al destino.

## Fase del viaje.
enum Phase { TO_PICKUP, TO_DESTINATION }

var order: Order
var accepted_at: float
var phase: Phase = Phase.TO_PICKUP


func _init(p_order: Order, p_accepted_at: float) -> void:
	order = p_order
	accepted_at = p_accepted_at


## Intersección a la que va el taxi ahora.
func current_target() -> int:
	return order.origin if phase == Phase.TO_PICKUP else order.destination


## Marca que el pasajero ya subió.
func pick_up() -> void:
	phase = Phase.TO_DESTINATION


## Momento límite para dejar al pasajero.
func deadline() -> float:
	return accepted_at + order.time_limit_s


## true si en el momento now ya se pasó del límite.
func is_late(now: float) -> bool:
	return now > deadline()


## El reloj del viaje se detiene seconds (el juego estuvo en pausa): el límite se corre igual.
func pause_for(seconds: float) -> void:
	accepted_at += maxf(seconds, 0.0)
