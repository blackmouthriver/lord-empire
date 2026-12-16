class_name District
extends RefCounted
## Un barrio de la ciudad (HU-34): nombre, color y su centro en el mapa (HU-74). Cada punto del
## mapa pertenece al barrio con el centro más cercano.

var id: String
var name_key: String
var color: Color
var center: Vector2


func _init(p_id: String, p_name_key: String, p_color: Color, p_center: Vector2) -> void:
	id = p_id
	name_key = p_name_key
	color = p_color
	center = p_center


## Crea un barrio desde los datos; null si falta el id, la clave o el centro.
static func from_dict(data: Dictionary) -> District:
	var p_id: String = data.get("id", "")
	var p_name_key: String = data.get("name_key", "")
	var p_color: Color = Color.from_string(str(data.get("color", "")), Color.WHITE)
	var raw: Variant = data.get("center")
	if p_id.is_empty() or p_name_key.is_empty() or not raw is Array or (raw as Array).size() != 2:
		return null
	var pair: Array = raw
	return District.new(p_id, p_name_key, p_color, Vector2(float(pair[0]), float(pair[1])))
