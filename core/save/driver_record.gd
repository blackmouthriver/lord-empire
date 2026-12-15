class_name DriverRecord
extends RefCounted
## Datos guardados de un conductor contratado (HU-22): dónde quedó y cómo va su salario.

var node: int = 0
## Salario pendiente y segundos sin cobrar.
var debt: float = 0.0
var unpaid_s: float = 0.0
var warned: bool = false


func _init(
	p_node: int = 0, p_debt: float = 0.0, p_unpaid_s: float = 0.0, p_warned: bool = false
) -> void:
	node = p_node
	debt = p_debt
	unpaid_s = p_unpaid_s
	warned = p_warned


## Diccionario para guardar.
func to_dict() -> Dictionary:
	return {"node": node, "debt": debt, "unpaid_s": unpaid_s, "warned": warned}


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
	return DriverRecord.new(int(node_value), data["debt"], data["unpaid_s"], warned_value)
