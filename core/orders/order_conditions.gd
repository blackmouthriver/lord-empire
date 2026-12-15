class_name OrderConditions
extends RefCounted
## Cómo cambian los pedidos nuevos por el clima (HU-24): cada cuánto salen, cuánto pagan y
## cuánto tiempo dan. 1 = normal.

var spawn_factor: float = 1.0
var pay_factor: float = 1.0
var time_factor: float = 1.0


func _init(p_spawn: float = 1.0, p_pay: float = 1.0, p_time: float = 1.0) -> void:
	spawn_factor = maxf(p_spawn, 0.01)
	pay_factor = maxf(p_pay, 0.0)
	time_factor = maxf(p_time, 0.01)


## Aplica los cambios a un pedido recién creado.
func apply(order: Order) -> void:
	order.pay = BigNumber.from_float(roundf(order.pay.to_float() * pay_factor))
	order.time_limit_s *= time_factor
