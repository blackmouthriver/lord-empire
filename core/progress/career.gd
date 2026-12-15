class_name Career
extends RefCounted
## Etapas de la vida del personaje (título, vivienda, carro) y su apariencia según el nivel.


## Índice de la etapa para un nivel: la última cuyo nivel mínimo ya se alcanzó.
static func stage_for(level: int, stage_levels: Array[int]) -> int:
	var stage: int = 0
	for i: int in stage_levels.size():
		if level >= stage_levels[i]:
			stage = i
	return stage


## Apariencia: 0 la inicial; 1 desde second_look_level.
static func look_for(level: int, second_look_level: int) -> int:
	return 1 if level >= second_look_level else 0
