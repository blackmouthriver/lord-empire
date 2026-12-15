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
## Piezas de su taxi y si está dañado (HU-53); vacío en guardados viejos (taxi nuevo).
var wears: Dictionary[String, float] = {}
var broken: bool = false
## Dónde va (HU-54, ChauffeurRules.Seat); los guardados viejos lo traen en la flotilla.
var seat: int = ChauffeurRules.Seat.FLEET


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
		"car": {"wears": wears.duplicate(), "broken": broken},
		"seat": seat,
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
	if stored != null:
		if not stored is Dictionary:
			return null
		record.profile = DriverProfile.from_dict(stored)
		if record.profile == null:
			return null
	if not record._read_car(data.get("car")) or not record._read_seat(data.get("seat")):
		return null
	return record


## Lee el taxi guardado (HU-53); sin datos es un taxi nuevo. false si está mal formado.
func _read_car(stored: Variant) -> bool:
	if stored == null:
		return true
	if not stored is Dictionary:
		return false
	var car: Dictionary = stored
	var saved_wears: Variant = car.get("wears")
	if not saved_wears is Dictionary or not car.get("broken") is bool:
		return false
	for key: Variant in saved_wears:
		if not SaveFields.is_number((saved_wears as Dictionary)[key]):
			return false
		wears[str(key)] = float((saved_wears as Dictionary)[key])
	broken = car["broken"]
	return true


## Lee dónde va el conductor (HU-54); sin dato va en la flotilla. false si está mal formado.
func _read_seat(stored: Variant) -> bool:
	if stored == null:
		return true
	if not SaveFields.is_number(stored) or not ChauffeurRules.is_valid_seat(int(stored)):
		return false
	seat = int(stored)
	return true
