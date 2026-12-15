class_name RentCharge
extends RefCounted
## Resultado de cobrar la renta del taxi en un paso de tiempo (HU-18).

## Dinero que se pagó en este paso (renta del paso más deuda vieja).
var paid: float
## Deuda que queda sin pagar.
var debt: float


func _init(p_paid: float, p_debt: float) -> void:
	paid = p_paid
	debt = p_debt
