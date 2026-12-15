class_name Order
extends RefCounted
## Un pedido de viaje: dónde recoger, a dónde llevar, cuánto paga y cuánto tiempo dura.

var id: int
var origin: int
var destination: int
## Cuadras de la ruta más corta de origen a destino.
var distance: int
var pay: BigNumber
## Segundos para completar el viaje una vez aceptado.
var time_limit_s: float
var created_at: float
## Momento (hora del reloj del juego) en que el pedido sin aceptar desaparece.
var expires_at: float
## Pasajero recurrente (HU-28): id del pasajero y paso de su historia; "" si es un pedido normal.
var passenger_id: String = ""
var story_step: int = -1


func _init(p_id: int, p_origin: int, p_destination: int, p_distance: int) -> void:
	id = p_id
	origin = p_origin
	destination = p_destination
	distance = p_distance


## true si es el viaje especial de un pasajero recurrente (con estrella).
func is_special() -> bool:
	return not passenger_id.is_empty()


## true si ya venció en el momento now.
func is_expired(now: float) -> bool:
	return now >= expires_at


## Fracción de vida que le queda (1 recién creado, 0 vencido).
func remaining_ratio(now: float) -> float:
	var lifetime: float = expires_at - created_at
	if lifetime <= 0.0:
		return 0.0
	return clampf((expires_at - now) / lifetime, 0.0, 1.0)
