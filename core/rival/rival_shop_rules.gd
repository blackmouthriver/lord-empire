class_name RivalShopRules
extends RefCounted
## Reglas de los negocios de los rivales (HU-61): cuándo un rival compra uno y cuánto cuesta
## quitárselo.


## Negocio que compra un rival al cerrar el día: con probabilidad chance, uno al azar de los
## libres; "" si no compra o no hay libres.
static func pick(free_ids: Array[String], chance: float, rng: RandomNumberGenerator) -> String:
	if free_ids.is_empty() or rng.randf_range(0.0, 1.0) >= clampf(chance, 0.0, 1.0):
		return ""
	return free_ids[rng.randi_range(0, free_ids.size() - 1)]


## Lo que cuesta quitarle a un rival un negocio que vale cost.
static func takeover_cost(cost: float, factor: float) -> float:
	return maxf(cost, 0.0) * maxf(factor, 1.0)
