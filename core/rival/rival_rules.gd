class_name RivalRules
extends RefCounted
## Reglas generales de los rivales (HU-23).


## Taxis que tiene el rival según la etapa del jugador: crece con él. Si la etapa pasa de la
## lista se usa el último valor; sin lista, ninguno.
static func taxis_for_stage(stage: int, taxis_by_stage: Array[int]) -> int:
	if taxis_by_stage.is_empty():
		return 0
	var index: int = clampi(stage, 0, taxis_by_stage.size() - 1)
	return maxi(taxis_by_stage[index], 0)
