class_name EconomySim
extends RefCounted
## Economía pasiva en pasos de tiempo: suma ingresos y resta gastos de cada fuente.
##
## La usan el juego activo (un paso por tick) y las ganancias offline (pasos grandes),
## para que los dos den el mismo resultado. El dinero nunca baja de 0.

var _sources: Array[IncomeSource] = []


## Agrega una fuente (si ya hay una con el mismo id, la reemplaza).
func add_source(source: IncomeSource) -> void:
	remove_source(source.id)
	_sources.append(source)


## Quita una fuente por id.
func remove_source(source_id: String) -> void:
	for source: IncomeSource in _sources:
		if source.id == source_id:
			_sources.erase(source)
			return


## Ganancia neta por segundo de todas las fuentes.
func net_per_second() -> float:
	var total: float = 0.0
	for source: IncomeSource in _sources:
		total += source.net_per_second()
	return total


## Avanza seconds segundos y devuelve el dinero nuevo (nunca negativo).
func step(money: BigNumber, seconds: float) -> BigNumber:
	var result: BigNumber = money.add(BigNumber.from_float(net_per_second() * seconds))
	return BigNumber.zero() if result.is_negative() else result


## Simula seconds segundos en pasos de step_s y devuelve el dinero final.
func simulate(money: BigNumber, seconds: float, step_s: float) -> BigNumber:
	var result: BigNumber = money
	var remaining: float = seconds
	while remaining > 0.0:
		var dt: float = minf(step_s, remaining)
		result = step(result, dt)
		remaining -= dt
	return result
