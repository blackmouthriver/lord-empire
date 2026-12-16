class_name CityLayout
extends RefCounted
## Geometría del barrio dibujado: dónde cae cada intersección y cada manzana en el mapa.
##
## La cuadrícula tiene columns × rows intersecciones separadas cell_size, con un margen
## alrededor. Las manzanas (edificios) quedan entre cuatro intersecciones.
## Cada intersección puede moverse un poco de su lugar (node_offsets, HU-74) para que las calles
## no se vean como una cuadrícula perfecta; quién se une con quién no cambia.

var columns: int
var rows: int
var cell_size: float
var margin: float
var street_width: float
## Desplazamiento de cada intersección, fila por fila (columna + fila × columns).
var _offsets: PackedVector2Array = PackedVector2Array()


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
	var layout: CityLayout = CityLayout.new(
		p_columns, p_rows, p_cell_size, p_margin, p_street_width
	)
	var offsets: Array = data.get("node_offsets", [])
	if offsets.size() == p_columns * p_rows:
		for raw: Variant in offsets:
			var pair: Array = raw if raw is Array and (raw as Array).size() == 2 else [0, 0]
			layout._offsets.append(Vector2(float(pair[0]), float(pair[1])))
	return layout


## Tamaño total del mapa en píxeles del mundo.
func map_size() -> Vector2:
	var width: float = (columns - 1) * cell_size + 2.0 * margin
	var height: float = (rows - 1) * cell_size + 2.0 * margin
	return Vector2(width, height)


## Rectángulo del mapa, con origen en (0, 0).
func map_rect() -> Rect2:
	return Rect2(Vector2.ZERO, map_size())


## Posición en el mundo de la intersección (columna, fila), con su desplazamiento.
func grid_to_world(cell: Vector2i) -> Vector2:
	var base: Vector2 = Vector2(margin + cell.x * cell_size, margin + cell.y * cell_size)
	if contains(cell) and not _offsets.is_empty():
		return base + _offsets[cell.x + cell.y * columns]
	return base


## Punto del mundo para una posición fraccionaria de la cuadrícula (ej. el centro de un barrio),
## mezclando las cuatro intersecciones que la rodean.
func grid_point(position: Vector2) -> Vector2:
	var limit: Vector2 = Vector2(columns - 1, rows - 1)
	var clamped: Vector2 = position.clamp(Vector2.ZERO, limit)
	var low: Vector2i = Vector2i(
		mini(floori(clamped.x), columns - 2), mini(floori(clamped.y), rows - 2)
	)
	low = low.max(Vector2i.ZERO)
	var t: Vector2 = clamped - Vector2(low)
	var top: Vector2 = grid_to_world(low).lerp(grid_to_world(low + Vector2i(1, 0)), t.x)
	var bottom: Vector2 = grid_to_world(low + Vector2i(0, 1)).lerp(
		grid_to_world(low + Vector2i(1, 1)), t.x
	)
	return top.lerp(bottom, t.y)


## Intersección (columna, fila) más cercana a un punto del mundo, dentro de la cuadrícula.
func world_to_grid(world_position: Vector2) -> Vector2i:
	var relative: Vector2 = (world_position - Vector2(margin, margin)) / cell_size
	var guess: Vector2i = Vector2i(
		clampi(roundi(relative.x), 0, columns - 1), clampi(roundi(relative.y), 0, rows - 1)
	)
	# Con intersecciones desplazadas, la más cercana puede ser una vecina de la estimada.
	var best: Vector2i = guess
	var best_distance: float = INF
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			var cell: Vector2i = guess + Vector2i(dx, dy)
			if contains(cell) and grid_to_world(cell).distance_to(world_position) < best_distance:
				best = cell
				best_distance = grid_to_world(cell).distance_to(world_position)
	return best


## true si (columna, fila) está dentro de la cuadrícula.
func contains(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < columns and cell.y < rows


## Rectángulos de las manzanas, fila por fila, sin invadir las calles.
func block_rects() -> Array[Rect2]:
	var blocks: Array[Rect2] = []
	for y: int in rows - 1:
		for x: int in columns - 1:
			blocks.append(block_rect(Vector2i(x, y)))
	return blocks


## Las cuatro esquinas de la manzana que queda abajo a la derecha de la intersección cell, sin
## invadir las calles (arriba-izquierda, arriba-derecha, abajo-derecha, abajo-izquierda).
func block_quad(cell: Vector2i) -> PackedVector2Array:
	var corners: Array[Vector2] = [
		grid_to_world(cell),
		grid_to_world(cell + Vector2i(1, 0)),
		grid_to_world(cell + Vector2i(1, 1)),
		grid_to_world(cell + Vector2i(0, 1)),
	]
	var half: float = street_width / 2.0
	var quad: PackedVector2Array = PackedVector2Array()
	for i: int in 4:
		var previous: Vector2 = corners[(i + 3) % 4]
		var next: Vector2 = corners[(i + 1) % 4]
		var corner: Vector2 = corners[i]
		# Se mete media calle desde cada una de las dos calles que forman la esquina.
		var along_next: Vector2 = (next - corner).normalized()
		var along_previous: Vector2 = (previous - corner).normalized()
		quad.append(corner + (along_next + along_previous) * half)
	return quad


## Rectángulo más grande alineado a los ejes dentro de la manzana de cell (para los edificios).
func block_rect(cell: Vector2i) -> Rect2:
	var quad: PackedVector2Array = block_quad(cell)
	var left: float = maxf(quad[0].x, quad[3].x)
	var right: float = minf(quad[1].x, quad[2].x)
	var top: float = maxf(quad[0].y, quad[1].y)
	var bottom: float = minf(quad[2].y, quad[3].y)
	return Rect2(left, top, maxf(right - left, 0.0), maxf(bottom - top, 0.0))


## Lugar para un edificio de tamaño size dentro de la manzana de cell, apoyado según anchor
## (0,0 = arriba a la izquierda; 1,1 = abajo a la derecha) y separado gap del borde. Si no cabe,
## se achica sin perder su forma.
func place_in_block(cell: Vector2i, size: Vector2, anchor: Vector2, gap: float) -> Rect2:
	var room: Rect2 = block_rect(cell).grow(-gap)
	var scale: float = minf(
		1.0, minf(room.size.x / maxf(size.x, 1.0), room.size.y / maxf(size.y, 1.0))
	)
	var fitted: Vector2 = size * maxf(scale, 0.0)
	return Rect2(room.position + (room.size - fitted) * anchor, fitted)
