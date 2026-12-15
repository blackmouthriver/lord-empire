class_name PayrollResult
extends RefCounted
## Resultado de cobrar el salario en un paso de tiempo.

## NONE: todo normal. WARNED: primera vez sin pago. QUIT: renunció por falta de pago.
enum Event { NONE, WARNED, QUIT }

## Dinero que se pagó en este paso.
var paid: float
var event: Event


func _init(p_paid: float, p_event: Event = Event.NONE) -> void:
	paid = p_paid
	event = p_event
