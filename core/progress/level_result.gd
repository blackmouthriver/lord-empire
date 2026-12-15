class_name LevelResult
extends RefCounted
## Resultado de sumar experiencia: nivel nuevo, experiencia dentro del nivel y niveles ganados.

var level: int
var xp: float
var levels_gained: int


func _init(p_level: int, p_xp: float, p_levels_gained: int) -> void:
	level = p_level
	xp = p_xp
	levels_gained = p_levels_gained
