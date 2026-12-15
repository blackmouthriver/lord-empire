class_name CityLayout
extends RefCounted
## Geometría del barrio dibujado: dónde cae cada intersección y cada manzana en el mapa.
##
## La cuadrícula tiene columns × rows intersecciones separadas cell_size, con un margen
## alrededor. Las manzanas (edificios) quedan entre cuatro intersecciones.

var columns: int
var rows: int
var cell_size: float
var margin: float
var street_width: float


func _init(
	p_columns: int, p_rows: int, p_cell_size: float, p_margin: float, p_street_width: float
) -> void:
	columns = p_columns
	rows = p_rows
	cell_size = p_cell_size
	margin = p_margin
	street_width = p_street_width


## Crea la geometría desde los datos del mapa.
static func from_dict(data: Dictionary) -> CityLayout:
	var p_columns: int = data.get("columns", 0)
	var p_rows: int = data.get("rows", 0)
	var p_cell_size: float = data.get("cell_size", 0.0)
	var p_margin: float = data.get("margin", 0.0)
	var p_street_width: float = data.get("street_width", 0.0)
	return CityLayout.new(p_columns, p_rows, p_cell_size, p_margin, p_street_width)


## Tamaño total del mapa en píxeles del mundo.
func map_size() -> Vector2:
	var width: float = (columns - 1) * cell_size + 2.0 * margin
	var height: float = (rows - 1) * cell_size + 2.0 * margin
	return Vector2(width, height)


## Rectángulo del mapa, con origen en (0, 0).
func map_rect() -> Rect2:
	return Rect2(Vector2.ZERO, map_size())


## Posición en el mundo de la intersección (columna, fila).
func grid_to_world(cell: Vector2i) -> Vector2:
	return Vector2(margin + cell.x * cell_size, margin + cell.y * cell_size)


## Intersección (columna, fila) más cercana a un punto del mundo, dentro de la cuadrícula.
func world_to_grid(world_position: Vector2) -> Vector2i:
	var relative: Vector2 = (world_position - Vector2(margin, margin)) / cell_size
	var column: int = clampi(roundi(relative.x), 0, columns - 1)
	var row: int = clampi(roundi(relative.y), 0, rows - 1)
	return Vector2i(column, row)


## true si (columna, fila) está dentro de la cuadrícula.
func contains(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < columns and cell.y < rows


## Rectángulos de las manzanas, fila por fila, sin invadir las calles.
func block_rects() -> Array[Rect2]:
	var blocks: Array[Rect2] = []
	var half_street: float = street_width / 2.0
	var side: float = cell_size - street_width
	for y: int in rows - 1:
		for x: int in columns - 1:
			var corner: Vector2 = grid_to_world(Vector2i(x, y)) + Vector2(half_street, half_street)
			blocks.append(Rect2(corner, Vector2(side, side)))
	return blocks
