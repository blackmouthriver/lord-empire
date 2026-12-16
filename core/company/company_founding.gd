class_name CompanyFounding
extends RefCounted
## Fundación de la empresa del jugador (HU-79): nombre que elige, logo y día en que nació
## (día del calendario, días desde 1970). Pasa al comprar el primer taxi propio.

## Nombre de la empresa; vacío = todavía no se funda.
var company_name: String = ""
## Logo elegido (índice de [founding.logos]).
var logo: int = 0
## Día de la fundación (días desde 1970); -1 = sin fundar.
var founded_day: int = -1


## true si la empresa ya se fundó.
func is_founded() -> bool:
	return not company_name.is_empty() and founded_day >= 0


## Nombre limpio: sin espacios de más y con largo entre min_length y max_length; "" si no sirve.
static func clean_name(raw: String, min_length: int, max_length: int) -> String:
	var parts: PackedStringArray = raw.strip_edges().split(" ", false)
	var text: String = " ".join(parts)
	if text.length() < maxi(min_length, 1) or text.length() > maxi(max_length, 1):
		return ""
	return text


## Funda la empresa. false si ya estaba fundada, el nombre no sirve o el logo no existe.
func found(
	raw_name: String, p_logo: int, logo_count: int, day: int, min_length: int, max_length: int
) -> bool:
	var text: String = clean_name(raw_name, min_length, max_length)
	if is_founded() or text.is_empty() or p_logo < 0 or p_logo >= logo_count or day < 0:
		return false
	company_name = text
	logo = p_logo
	founded_day = day
	return true


## Diccionario para guardar.
func to_dict() -> Dictionary:
	return {"name": company_name, "logo": logo, "day": founded_day}


## Lee lo guardado; null si está mal formado.
static func from_dict(data: Dictionary) -> CompanyFounding:
	var raw_name: Variant = data.get("name")
	var raw_logo: Variant = data.get("logo")
	var raw_day: Variant = data.get("day")
	if not raw_name is String or not SaveFields.is_number(raw_logo):
		return null
	if not SaveFields.is_number(raw_day) or float(raw_logo) < 0.0:
		return null
	var founding: CompanyFounding = CompanyFounding.new()
	founding.company_name = raw_name
	founding.logo = int(raw_logo)
	founding.founded_day = int(raw_day) if not founding.company_name.is_empty() else -1
	return founding
