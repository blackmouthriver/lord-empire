class_name ShopRules
extends RefCounted
## Reglas de los negocios (HU-37): ingreso por nivel con multiplicador en los niveles hito,
## precio de subir de nivel y la decisión de precio (bajo, normal o alto).
##
## Precio bajo: menos ganancia pero más clientes (sube la reputación al cobrar). Precio alto:
## más ganancia pero baja la reputación al cobrar.

enum Price { LOW, NORMAL, HIGH }

## Niveles en los que el ingreso se multiplica por milestone_factor.
var milestones: Array[int] = []
var milestone_factor: float = 2.0
var max_level: int = 100
## Factor de ingreso y cambio de reputación al cobrar, por precio.
var price_factors: Array[float] = [0.8, 1.0, 1.25]
var price_reputation: Array[int] = [1, 0, -1]


## Arma las reglas desde config; null si no tienen sentido.
static func from_dict(data: Dictionary) -> ShopRules:
	var rules: ShopRules = ShopRules.new()
	var list: Variant = data.get("milestones", [])
	if not list is Array:
		return null
	for value: Variant in list:
		rules.milestones.append(int(value))
	rules.milestone_factor = float(data.get("milestone_factor", 2.0))
	rules.max_level = int(data.get("max_level", 100))
	var factors: Variant = data.get("price_factors", [])
	var reputation: Variant = data.get("price_reputation", [])
	if not factors is Array or not reputation is Array:
		return null
	if (factors as Array).size() != 3 or (reputation as Array).size() != 3:
		return null
	rules.price_factors.clear()
	rules.price_reputation.clear()
	for i: int in 3:
		rules.price_factors.append(float(factors[i]))
		rules.price_reputation.append(int(reputation[i]))
	return rules if rules.is_valid() else null


## true si los números tienen sentido.
func is_valid() -> bool:
	if milestone_factor < 1.0 or max_level < 1:
		return false
	for factor: float in price_factors:
		if factor <= 0.0:
			return false
	return true


## Multiplicador por los hitos alcanzados en level.
func milestone_multiplier(level: int) -> float:
	var result: float = 1.0
	for milestone: int in milestones:
		if level >= milestone:
			result *= milestone_factor
	return result


## Ingreso de un negocio en seconds de juego.
func income(spec: ShopSpec, level: int, price: Price, seconds: float) -> float:
	if level < 1:
		return 0.0
	var per_minute: float = spec.income_per_minute * level * milestone_multiplier(level)
	return per_minute * price_factors[price] * maxf(seconds, 0.0) / 60.0


## Precio de subir del nivel level al siguiente.
func upgrade_cost(spec: ShopSpec, level: int) -> float:
	return spec.level_cost * pow(spec.level_growth, maxi(level - 1, 0))


## Próximo nivel hito después de level; 0 si no quedan.
func next_milestone(level: int) -> int:
	for milestone: int in milestones:
		if milestone > level:
			return milestone
	return 0


## Cambio de reputación al cobrar con ese precio.
func reputation_delta(price: Price) -> int:
	return price_reputation[price]
