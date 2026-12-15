class_name Leveling
extends RefCounted
## Curva de niveles: pasar del nivel n al n+1 cuesta base × growth^(n-1) de experiencia.


## Experiencia que falta para pasar del nivel level al siguiente.
static func xp_to_next(level: int, base: float, growth: float) -> float:
	return base * pow(growth, level - 1)


## Suma experiencia; la que sobra pasa al nivel siguiente y puede subir varios niveles.
static func add_xp(level: int, xp: float, gained: float, base: float, growth: float) -> LevelResult:
	var new_level: int = level
	var new_xp: float = xp + gained
	while new_xp >= xp_to_next(new_level, base, growth):
		new_xp -= xp_to_next(new_level, base, growth)
		new_level += 1
	return LevelResult.new(new_level, new_xp, new_level - level)


## Fracción de la barra del nivel actual (0 a 1).
static func progress_ratio(level: int, xp: float, base: float, growth: float) -> float:
	return clampf(xp / xp_to_next(level, base, growth), 0.0, 1.0)
