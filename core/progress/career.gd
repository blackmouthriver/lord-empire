class_name Career
extends RefCounted
## Etapas de la vida del personaje según el nivel. Cada etapa trae título, vivienda, carro
## y ropa propios: la apariencia del personaje es el mismo índice de la etapa.


## Índice de la etapa para un nivel: la última cuyo nivel mínimo ya se alcanzó.
static func stage_for(level: int, stage_levels: Array[int]) -> int:
	var stage: int = 0
	for i: int in stage_levels.size():
		if level >= stage_levels[i]:
			stage = i
	return stage
