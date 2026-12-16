class_name RivalCompany
extends RefCounted
## Una empresa rival de la ciudad (HU-55): nombre, color, base, personalidad y cuántos taxis
## saca en cada etapa del jugador.

var id: String = ""
var name_key: String = ""
var color: Color = Color.WHITE
var base_node: int = 0
var personality: RivalPersonality = null
## Taxis por etapa del jugador; 0 = todavía no llega a la ciudad.
var taxis_by_stage: Array[int] = []
## true si el jugador la puede comprar cuando esté vencida (HU-56); Salgado no vende.
var buyable: bool = true
## Año en que se fundó (HU-79); 0 = sin dato.
var founded_year: int = 0


## Arma la empresa desde config; personalities es [rival.personalities]. null si falta algo.
static func from_dict(data: Dictionary, personalities: Dictionary) -> RivalCompany:
	var company: RivalCompany = RivalCompany.new()
	var texts: Array[Variant] = [data.get("id"), data.get("name_key"), data.get("color")]
	for value: Variant in texts:
		if not value is String or (value as String).is_empty():
			return null
	if not Color.html_is_valid(data["color"]) or not SaveFields.is_number(data.get("base_node")):
		return null
	var style: Variant = data.get("personality")
	var style_data: Variant = personalities.get(style) if style is String else null
	if not style_data is Dictionary:
		return null
	company.personality = RivalPersonality.from_dict(style, style_data)
	company.taxis_by_stage = _int_list(data.get("taxis_by_stage"))
	if company.personality == null or company.taxis_by_stage.is_empty():
		return null
	company.id = data["id"]
	company.name_key = data["name_key"]
	company.color = Color.html(data["color"])
	company.base_node = int(data["base_node"])
	return company if company._read_extras(data) else null


## Datos opcionales: si vende (HU-56) y año de fundación (HU-79). false si no tienen sentido.
func _read_extras(data: Dictionary) -> bool:
	var sells: Variant = data.get("buyable", true)
	var year: Variant = data.get("founded", 0)
	if not sells is bool or not SaveFields.is_number(year) or float(year) < 0.0:
		return false
	buyable = sells
	founded_year = int(year)
	return true


## Todas las empresas de [rival] ([rival.companies] con [rival.personalities]); vacía si alguna
## está mal formada o se repite un id.
static func list_from(section: Dictionary) -> Array[RivalCompany]:
	var result: Array[RivalCompany] = []
	var raw: Variant = section.get("companies")
	var styles: Variant = section.get("personalities")
	if not raw is Array or not styles is Dictionary:
		return result
	var ids: Array[String] = []
	for entry: Variant in raw:
		var company: RivalCompany = (
			RivalCompany.from_dict(entry, styles) if entry is Dictionary else null
		)
		if company == null or ids.has(company.id):
			return [] as Array[RivalCompany]
		ids.append(company.id)
		result.append(company)
	return result


## Taxis que saca en la etapa stage del jugador.
func taxis_for_stage(stage: int) -> int:
	return RivalRules.taxis_for_stage(stage, taxis_by_stage)


static func _int_list(raw: Variant) -> Array[int]:
	var result: Array[int] = []
	if not raw is Array:
		return result
	for value: Variant in raw:
		if not SaveFields.is_number(value) or float(value) < 0.0:
			return [] as Array[int]
		result.append(int(value))
	return result
