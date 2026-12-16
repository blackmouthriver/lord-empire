class_name OrderRules
extends RefCounted
## Valores de balance de los pedidos (sección "orders" de config/balance.json) y sus fórmulas.

var base_pay: float = 0.0
var pay_per_unit: float = 0.0
var spawn_interval_s: float = 0.0
var max_visible: int = 0
var expire_s: float = 0.0
var time_limit_base_s: float = 0.0
var time_limit_per_unit_s: float = 0.0
## Los pedidos salen a no más de estas cuadras (en línea recta) del taxi del jugador; 0 = toda
## la ciudad (HU-74, mapa real).
var spawn_radius_blocks: float = 0.0
## Un viaje no va más lejos que estas cuadras en línea recta; 0 = sin tope.
var max_trip_blocks: float = 0.0


## Crea las reglas desde la sección "orders" de la configuración.
static func from_dict(data: Dictionary) -> OrderRules:
	var rules: OrderRules = OrderRules.new()
	rules.base_pay = data.get("base_pay", 0.0)
	rules.pay_per_unit = data.get("pay_per_unit", 0.0)
	rules.spawn_interval_s = data.get("spawn_interval_s", 0.0)
	rules.max_visible = data.get("max_visible", 0)
	rules.expire_s = data.get("expire_s", 0.0)
	rules.time_limit_base_s = data.get("time_limit_base_s", 0.0)
	rules.time_limit_per_unit_s = data.get("time_limit_per_unit_s", 0.0)
	rules.spawn_radius_blocks = data.get("spawn_radius_blocks", 0.0)
	rules.max_trip_blocks = data.get("max_trip_blocks", 0.0)
	return rules


## Pago estimado: distancia de la ruta (cuadras) por pago por cuadra, más el pago base.
func pay_for(distance: int) -> BigNumber:
	return BigNumber.from_float(base_pay + pay_per_unit * distance)


## Segundos que tiene el taxista para completar el viaje.
func time_limit_for(distance: int) -> float:
	return time_limit_base_s + time_limit_per_unit_s * distance
