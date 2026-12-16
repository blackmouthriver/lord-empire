class_name ShopSpec
extends RefCounted
## Un negocio que se puede comprar (HU-37 de barrio, HU-39 de ciudad): precio, ingreso por
## minuto en nivel 1, precio de subir de nivel, etapa desde la que se abre y efecto especial.

const NO_NODE: int = -1

var id: String = ""
var name_key: String = ""
var cost: float = 0.0
var income_per_minute: float = 0.0
## Precio de pasar del nivel 1 al 2; cada nivel cuesta level_growth veces el anterior.
var level_cost: float = 0.0
var level_growth: float = 1.0
## Etapa del jugador (0 = taxista novato) desde la que se puede comprar.
var unlock_stage: int = 0
## Efecto en la empresa (HU-39): "repair", "fuel" o vacío.
var effect: String = ""
## Cuánto vale el efecto (0,2 = 20 % menos).
var effect_value: float = 0.0
## Todos sus efectos (HU-51): nombre -> valor, incluido effect. "repair" y "fuel" abaratan,
## "orders" acorta la espera de pedidos, "dispatch" hace rendir más a los conductores,
## "reputation" sube la reputación al cobrar y "news" cuenta noticias a favor.
var effects: Dictionary[String, float] = {}
## Salario por hora de cada empleado (HU-50).
var employee_salary: float = 0.0
## Esquina del mapa donde está su edificio (HU-48); NO_NODE si no sale en el mapa.
var node: int = NO_NODE
## Horas pico (HU-80): nombre de [businesses.demand.peaks]; vacío = vende igual todo el día.
var peak: String = ""


## Arma el negocio desde config; null si falta un dato o no tiene sentido.
static func from_dict(data: Dictionary) -> ShopSpec:
	for key: String in ["id", "name_key"]:
		if not data.get(key) is String:
			return null
	for key: String in ["cost", "income_per_minute", "level_cost"]:
		if not (data.get(key) is float or data.get(key) is int):
			return null
	var spec: ShopSpec = ShopSpec.new()
	spec.id = data["id"]
	spec.name_key = data["name_key"]
	spec.cost = data["cost"]
	spec.income_per_minute = data["income_per_minute"]
	spec.level_cost = data["level_cost"]
	spec.level_growth = float(data.get("level_growth", 1.0))
	spec.unlock_stage = int(data.get("unlock_stage", 0))
	spec.effect = str(data.get("effect", ""))
	spec.effect_value = float(data.get("effect_value", 0.0))
	if not spec.effect.is_empty():
		spec.effects[spec.effect] = spec.effect_value
	var more: Variant = data.get("effects", {})
	if not more is Dictionary:
		return null
	for key: Variant in more:
		var value: Variant = (more as Dictionary)[key]
		if not (value is float or value is int):
			return null
		spec.effects[str(key)] = float(value)
	spec.node = int(data.get("node", NO_NODE))
	spec.employee_salary = float(data.get("employee_salary", 0.0))
	spec.peak = str(data.get("peak", ""))
	return spec if spec.is_valid() else null


## true si los números tienen sentido.
func is_valid() -> bool:
	var numbers: bool = (
		cost >= 0.0 and income_per_minute > 0.0 and level_cost > 0.0 and level_growth >= 1.0
	)
	var effect_ok: bool = true
	for value: float in effects.values():
		effect_ok = effect_ok and value > 0.0 and value < 1.0
	var staff_ok: bool = employee_salary >= 0.0 and node >= NO_NODE
	return not id.is_empty() and numbers and unlock_stage >= 0 and effect_ok and staff_ok
