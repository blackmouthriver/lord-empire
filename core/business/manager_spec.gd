class_name ManagerSpec
extends RefCounted
## Un gerente que se contrata para un negocio (HU-38): con él el negocio produce también
## offline. skill (0 a 1) es cuánto rinde frente a jugar activo; cobra salario por hora.

var id: String = ""
var name_key: String = ""
var hire_cost: float = 0.0
var salary_per_hour: float = 0.0
var skill: float = 1.0


## Arma el gerente desde config; null si falta un dato o no tiene sentido.
static func from_dict(data: Dictionary) -> ManagerSpec:
	for key: String in ["id", "name_key"]:
		if not data.get(key) is String:
			return null
	for key: String in ["hire_cost", "salary_per_hour", "skill"]:
		if not (data.get(key) is float or data.get(key) is int):
			return null
	var spec: ManagerSpec = ManagerSpec.new()
	spec.id = data["id"]
	spec.name_key = data["name_key"]
	spec.hire_cost = data["hire_cost"]
	spec.salary_per_hour = data["salary_per_hour"]
	spec.skill = data["skill"]
	return spec if spec.is_valid() else null


## true si los números tienen sentido. Ningún gerente rinde más que jugar activo.
func is_valid() -> bool:
	return (
		not id.is_empty()
		and hire_cost >= 0.0
		and salary_per_hour >= 0.0
		and skill > 0.0
		and skill <= 1.0
	)


## Lo que deja offline un negocio que en activo haría income: income × skill menos el salario
## de seconds. Puede ser negativo si el gerente cuesta más de lo que produce.
func offline_net(income: float, seconds: float) -> float:
	var hours: float = maxf(seconds, 0.0) / 3600.0
	return maxf(income, 0.0) * skill - salary_per_hour * hours
