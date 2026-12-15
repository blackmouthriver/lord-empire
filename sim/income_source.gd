class_name IncomeSource
extends RefCounted
## Una fuente de dinero pasivo (conductor, negocio) o un gasto fijo (alquiler, salario).

var id: String
var income_per_s: float
var cost_per_s: float


func _init(p_id: String, p_income_per_s: float, p_cost_per_s: float) -> void:
	id = p_id
	income_per_s = p_income_per_s
	cost_per_s = p_cost_per_s


## Ganancia neta por segundo.
func net_per_second() -> float:
	return income_per_s - cost_per_s
