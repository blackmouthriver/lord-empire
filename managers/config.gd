extends Node
## Valores de balance leídos de config/balance.json al arrancar.
##
## Ningún número de balance vive en el código: se piden aquí por sección y clave.

const BALANCE_PATH: String = "res://config/balance.json"

var _balance: Dictionary = {}


func _init() -> void:
	_balance = load_json(BALANCE_PATH)


## Valor numérico de balance; avisa con un error si no existe.
func get_float(section: String, key: String) -> float:
	var values: Dictionary = _balance.get(section, {})
	if not values.has(key):
		push_error("Falta el valor de balance %s.%s" % [section, key])
		return 0.0
	return values[key]


## Lista de enteros de balance (por ejemplo, los niveles de cada etapa).
func get_int_array(section: String, key: String) -> Array[int]:
	var result: Array[int] = []
	var values: Dictionary = _balance.get(section, {})
	var raw: Array = values.get(key, [])
	for item: float in raw:
		result.append(roundi(item))
	if raw.is_empty():
		push_error("Falta la lista de balance %s.%s" % [section, key])
	return result


## Sección completa de balance (por ejemplo "orders"); vacía si no existe.
func get_section(section: String) -> Dictionary:
	if not _balance.has(section):
		push_error("Falta la sección de balance %s" % section)
		return {}
	var values: Dictionary = _balance[section]
	return values


## Lee un JSON del proyecto (res://) y lo devuelve como Dictionary; vacío si falla.
func load_json(path: String) -> Dictionary:
	var text: String = FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		return parsed
	push_error("No se pudo leer el JSON %s" % path)
	return {}
