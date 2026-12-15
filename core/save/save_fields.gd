class_name SaveFields
extends RefCounted
## Lectura segura de datos del guardado: no confía en el archivo.


## Lee las llaves como números finitos; vacío si alguna falta o no es número.
static func numbers(data: Dictionary, keys: Array[String]) -> Dictionary[String, float]:
	var result: Dictionary[String, float] = {}
	for key: String in keys:
		var raw: Variant = data.get(key)
		if not is_number(raw):
			return {}
		var number: float = raw
		result[key] = number
	return result


## true si value es un número entero o un decimal finito.
static func is_number(value: Variant) -> bool:
	if value is int:
		return true
	if value is float:
		var number: float = value
		return is_finite(number)
	return false
