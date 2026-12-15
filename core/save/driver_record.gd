class_name DriverRecord
extends RefCounted
## Datos guardados de un conductor contratado (HU-22): dónde quedó y cómo va su salario.

## Nivel de los conductores de antes de HU-52 (con experiencia).
const DEFAULT_TIER: int = 1

var node: int = 0
## Salario pendiente y segundos sin cobrar.
var debt: float = 0.0
var unpaid_s: float = 0.0
var warned: bool = false
## Nombre, nivel y viajes (HU-52); los guardados viejos traen un conductor con experiencia.
var profile: DriverProfile = DriverProfile.new("", DEFAULT_TIER)


func _init(
	p_node: int = 0, p_debt: float = 0.0, p_unpaid_s: float = 0.0, p_warned: bool = false
) -> void:
	node = p_node
	debt = p_debt
	unpaid_s = p_unpaid_s
	warned = p_warned


## Diccionario para guardar.
func to_dict() -> Dictionary:
	return {
		"node": node,
		"debt": debt,
		"unpaid_s": unpaid_s,
		"warned": warned,
		"profile": profile.to_dict(),
	}


## Lee un conductor guardado; null si está mal formado.
static func from_dict(data: Dictionary) -> DriverRecord:
	var keys: Array[String] = ["node", "debt", "unpaid_s"]
	for key: String in keys:
		if not (data.get(key) is float or data.get(key) is int):
			return null
	var warned_value: Variant = data.get("warned")
	if not warned_value is bool:
		return null
	var node_value: float = data["node"]
	var record: DriverRecord = DriverRecord.new(
		int(node_value), data["debt"], data["unpaid_s"], warned_value
	)
	var stored: Variant = data.get("profile")
	if stored == null:
		return record
	if not stored is Dictionary:
		return null
	record.profile = DriverProfile.from_dict(stored)
	return record if record.profile != null else null
