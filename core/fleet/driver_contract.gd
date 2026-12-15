class_name DriverContract
extends RefCounted
## Salario del conductor: se cobra por tiempo de juego. Si no alcanza el dinero, la deuda
## crece, el conductor avisa una vez y renuncia si pasa grace_s sin cobrar.

const SECONDS_PER_HOUR: float = 3600.0

var salary_per_hour: float
var grace_s: float
## Salario pendiente de pagar.
var debt: float = 0.0
## Segundos seguidos sin poder pagar.
var unpaid_s: float = 0.0
var warned: bool = false


func _init(p_salary_per_hour: float, p_grace_s: float) -> void:
	salary_per_hour = p_salary_per_hour
	grace_s = p_grace_s


## Suma el salario de seconds y lo paga si money alcanza para toda la deuda.
func charge(money: float, seconds: float) -> PayrollResult:
	debt += salary_per_hour / SECONDS_PER_HOUR * seconds
	if money >= debt:
		var paid: float = debt
		debt = 0.0
		unpaid_s = 0.0
		warned = false
		return PayrollResult.new(paid)
	unpaid_s += seconds
	if unpaid_s >= grace_s:
		return PayrollResult.new(0.0, PayrollResult.Event.QUIT)
	if not warned:
		warned = true
		return PayrollResult.new(0.0, PayrollResult.Event.WARNED)
	return PayrollResult.new(0.0)


## true si hay salario sin pagar.
func is_behind() -> bool:
	return unpaid_s > 0.0
