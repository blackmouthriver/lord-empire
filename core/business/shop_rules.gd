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
## Empleados (HU-50): cada uno suma employee_bonus al ingreso; hasta max_employees por negocio.
var employee_bonus: float = 0.0
var max_employees: int = 0
## Parte del ingreso que se va en insumos (HU-50).
var supplies_ratio: float = 0.0
## Arriendo por hora como parte del precio del negocio (HU-80).
var rent_ratio: float = 0.0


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
	rules.employee_bonus = float(data.get("employee_bonus", 0.0))
	rules.max_employees = int(data.get("max_employees", 0))
	rules.supplies_ratio = float(data.get("supplies_ratio", 0.0))
	rules.rent_ratio = float(data.get("rent_ratio_per_hour", 0.0))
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
	if employee_bonus < 0.0 or max_employees < 0 or supplies_ratio < 0.0 or supplies_ratio >= 1.0:
		return false
	if rent_ratio < 0.0:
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


## Ingreso de un negocio en seconds de juego, antes de costos; cada empleado (HU-50) suma
## employee_bonus y demand (HU-80) multiplica según barrio, competencia, hora y noticias.
func income(
	spec: ShopSpec,
	level: int,
	price: Price,
	seconds: float,
	employees: int = 0,
	demand: float = 1.0
) -> float:
	if level < 1:
		return 0.0
	var per_minute: float = spec.income_per_minute * level * milestone_multiplier(level)
	var staff: float = 1.0 + employee_bonus * clampi(employees, 0, max_employees)
	var sold: float = per_minute * price_factors[price] * staff * maxf(demand, 0.0)
	return sold * maxf(seconds, 0.0) / 60.0


## Cuentas de un negocio en seconds de juego (HU-50, HU-80): ingreso con la demanda, insumos,
## salarios de los empleados y arriendo. El gerente lo suma quien lo sabe (ShopStaff).
func ledger(
	spec: ShopSpec, level: int, price: Price, employees: int, seconds: float, demand: float = 1.0
) -> ShopLedger:
	var result: ShopLedger = ShopLedger.new()
	result.income = income(spec, level, price, seconds, employees, demand)
	result.supplies = result.income * supplies_ratio
	var hours: float = maxf(seconds, 0.0) / 3600.0
	result.staff = spec.employee_salary * clampi(employees, 0, max_employees) * hours
	result.rent = rent_per_hour(spec) * hours
	return result


## Arriendo por hora del local.
func rent_per_hour(spec: ShopSpec) -> float:
	return spec.cost * rent_ratio


## Horas de juego para recuperar lo que costó el negocio en nivel 1, precio normal, sin
## empleados y con demanda normal; INF si no deja ganancia.
func payback_hours(spec: ShopSpec) -> float:
	var hourly: float = ledger(spec, 1, Price.NORMAL, 0, 3600.0).net()
	return spec.cost / hourly if hourly > 0.0 else INF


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
