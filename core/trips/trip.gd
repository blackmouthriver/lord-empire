class_name Trip
extends RefCounted
## Viaje en curso: primero se va al origen, ahí se espera a que el jugador recoja al pasajero
## (HU-59) y luego se va al destino.

## Fase del viaje. AT_PICKUP va al final para no cambiar los números de los guardados.
enum Phase { TO_PICKUP, TO_DESTINATION, AT_PICKUP }

var order: Order
var accepted_at: float
var phase: Phase = Phase.TO_PICKUP
## Segundos que el pasajero lleva esperando en el taxi parado (HU-59).
var waited_s: float = 0.0
## true si el pasajero subió solo porque nadie lo recogió a tiempo (cuenta para HU-58).
var late_pickup: bool = false


func _init(p_order: Order, p_accepted_at: float) -> void:
	order = p_order
	accepted_at = p_accepted_at


## Intersección a la que va el taxi ahora.
func current_target() -> int:
	return order.destination if phase == Phase.TO_DESTINATION else order.origin


## El taxi llegó al origen: el pasajero espera a que lo recojan.
func arrive_at_pickup() -> void:
	phase = Phase.AT_PICKUP
	waited_s = 0.0


## Pasa seconds esperando en el origen (el reloj del viaje no corre). true si se pasó de
## max_wait_s: el pasajero sube solo y cuenta como recogida tarde.
func wait_at_pickup(seconds: float, max_wait_s: float) -> bool:
	if phase != Phase.AT_PICKUP:
		return false
	var step: float = maxf(seconds, 0.0)
	waited_s += step
	pause_for(step)
	if waited_s < max_wait_s:
		return false
	late_pickup = true
	return true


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
