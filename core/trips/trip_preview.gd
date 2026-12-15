class_name TripPreview
extends RefCounted
## Lo que se muestra al tocar un pedido: si se puede aceptar y si alcanza la gasolina.

var order: Order
## Cuadras desde el taxi hasta el origen.
var pickup_distance: int
var accept_check: TripRules.AcceptCheck
var fuel_enough: bool


func _init(
	p_order: Order, p_pickup_distance: int, p_check: TripRules.AcceptCheck, p_fuel_enough: bool
) -> void:
	order = p_order
	pickup_distance = p_pickup_distance
	accept_check = p_check
	fuel_enough = p_fuel_enough


## true si el botón Aceptar debe estar habilitado.
func can_accept() -> bool:
	return accept_check == TripRules.AcceptCheck.OK
