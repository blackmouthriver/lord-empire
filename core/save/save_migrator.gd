class_name SaveMigrator
extends RefCounted
## Lleva el contenido de un guardado viejo a la versión actual, paso a paso.
##
## Cada paso es una función que recibe el contenido de la versión N y devuelve el de N + 1.
## El contenido guarda su versión en la llave "save_version".

const VERSION_KEY: String = "save_version"

## Pasos: versión de origen (int) -> Callable(Dictionary) -> Dictionary.
var _steps: Dictionary = {}


func _init(steps: Dictionary = {}) -> void:
	_steps = steps


## Versión de un contenido; 0 si no la trae o no es un número entero positivo.
static func version_of(payload: Dictionary) -> int:
	var raw: Variant = payload.get(VERSION_KEY)
	if not (raw is float or raw is int):
		return 0
	var number: float = raw
	if number < 1.0 or number != floorf(number):
		return 0
	return int(number)


## Devuelve el contenido en target_version, o un diccionario vacío si no se puede
## (sin versión, más nuevo que el juego o falta un paso).
func migrate(payload: Dictionary, target_version: int) -> Dictionary:
	var version: int = version_of(payload)
	if version == 0 or version > target_version:
		return {}
	var current: Dictionary = payload.duplicate(true)
	while version < target_version:
		if not _steps.has(version):
			return {}
		var step: Callable = _steps[version]
		current = step.call(current)
		version += 1
		current[VERSION_KEY] = version
	return current
