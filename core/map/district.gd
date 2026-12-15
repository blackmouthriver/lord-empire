class_name District
extends RefCounted
## Un barrio de la ciudad (HU-34): nombre, color y el rectángulo de esquinas que cubre.
##
## from_cell y to_cell son esquinas (columna, fila) incluidas, con from_cell <= to_cell.

var id: String
var name_key: String
var color: Color
var from_cell: Vector2i
var to_cell: Vector2i


func _init(
	p_id: String, p_name_key: String, p_color: Color, p_from: Vector2i, p_to: Vector2i
) -> void:
	id = p_id
	name_key = p_name_key
	color = p_color
	from_cell = p_from
	to_cell = p_to


## Crea un barrio desde los datos; null si falta el id, la clave o el rectángulo está al revés.
static func from_dict(data: Dictionary) -> District:
	var p_id: String = data.get("id", "")
	var p_name_key: String = data.get("name_key", "")
	var p_color: Color = Color.from_string(str(data.get("color", "")), Color.WHITE)
	var p_from: Vector2i = _cell(data.get("from", []))
	var p_to: Vector2i = _cell(data.get("to", []))
	var ordered: bool = p_from.x <= p_to.x and p_from.y <= p_to.y
	if p_id.is_empty() or p_name_key.is_empty() or not ordered or p_from.x < 0 or p_from.y < 0:
		return null
	return District.new(p_id, p_name_key, p_color, p_from, p_to)


## true si la esquina (columna, fila) es de este barrio.
func contains(cell: Vector2i) -> bool:
	return (
		cell.x >= from_cell.x
		and cell.y >= from_cell.y
		and cell.x <= to_cell.x
		and cell.y <= to_cell.y
	)


## Centro del barrio en coordenadas de cuadrícula (puede caer entre esquinas).
func center() -> Vector2:
	return (Vector2(from_cell) + Vector2(to_cell)) / 2.0


static func _cell(raw: Variant) -> Vector2i:
	if not raw is Array or (raw as Array).size() != 2:
		return Vector2i(-1, -1)
	var pair: Array = raw
	return Vector2i(int(pair[0]), int(pair[1]))
