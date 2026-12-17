class_name BlockArt
extends RefCounted
## Relleno de la ciudad (HU-76, HU-74): en cada lote libre del mapa va un grupo de casas con
## techos de colores, edificios medianos, una torre, un parque o un árbol, según lo que diga el
## mapa. Se dibujan con volumen (BuildingArt): primero todas las sombras y luego los edificios.

enum Part { HOUSE, BLOCK }

const LOT_SIZE: Vector2 = Vector2(64.0, 64.0)
const LAWN_COLOR: Color = Color(0.45, 0.68, 0.36)
const PATH_COLOR: Color = Color(0.86, 0.8, 0.62)
const TREE_COLOR: Color = Color(0.27, 0.58, 0.27)
const TREE_RADIUS: float = 11.0
const PATH_WIDTH: float = 6.0
const ROOF_COLORS: Array[Color] = [
	Color(0.85, 0.36, 0.3),
	Color(0.36, 0.5, 0.78),
	Color(0.92, 0.6, 0.3),
	Color(0.55, 0.42, 0.7),
	Color(0.4, 0.62, 0.45),
]
const BUILDING_COLORS: Array[Color] = [
	Color(0.93, 0.88, 0.78),
	Color(0.78, 0.84, 0.92),
	Color(0.9, 0.76, 0.68),
	Color(0.82, 0.86, 0.76),
	Color(0.7, 0.72, 0.78),
]
const HOUSE_SIZE: Vector2 = Vector2(27.0, 26.0)
const HOUSE_HEIGHT: float = 20.0
const YARD_COLOR: Color = Color(0.56, 0.74, 0.44)
const MIDRISE_SIZE: Vector2 = Vector2(27.0, 38.0)
const MIDRISE_HEIGHTS: Array[float] = [26.0, 32.0, 38.0]
const TOWER_SIZE: Vector2 = Vector2(42.0, 40.0)
const TOWER_HEIGHTS: Array[float] = [56.0, 68.0, 80.0]


## Sombras del lote de tipo kind con centro en center (van antes que los edificios).
static func draw_lot_shadow(
	canvas: BatchCanvas, center: Vector2, kind: String, variant: int
) -> void:
	for part: Array in _parts(center, kind, variant):
		BuildingArt.draw_shadow(canvas, part[1], part[2])


## Dibuja el lote de tipo kind ("houses", "midrise", "tower", "park", "tree") con centro en
## center; variant cambia colores y alturas para que no se vean todos iguales.
static func draw_lot(canvas: BatchCanvas, center: Vector2, kind: String, variant: int) -> void:
	match kind:
		"park":
			_park(canvas, Rect2(center - LOT_SIZE / 2.0, LOT_SIZE))
		"tree":
			BuildingArt.draw_tree(canvas, center, TREE_RADIUS, TREE_COLOR)
		"houses":
			_yard(canvas, center, variant)
			_draw_parts(canvas, _parts(center, kind, variant))
		_:
			_draw_parts(canvas, _parts(center, kind, variant))


static func _draw_parts(canvas: BatchCanvas, parts: Array) -> void:
	for part: Array in parts:
		if part[0] == Part.HOUSE:
			BuildingArt.draw_house(canvas, part[1], part[2], part[3])
		else:
			BuildingArt.draw_block(canvas, part[1], part[2], part[3])


## Jardín de las casas con un árbol atrás (de un lado o del otro según variant).
static func _yard(canvas: BatchCanvas, center: Vector2, variant: int) -> void:
	canvas.draw_rect(Rect2(center - LOT_SIZE / 2.0, LOT_SIZE).grow(-1.0), YARD_COLOR)
	var side: float = -1.0 if variant % 2 == 0 else 1.0
	BuildingArt.draw_tree(canvas, center + Vector2(side * 20.0, -22.0), 8.0, TREE_COLOR)


## Piezas del lote: [tipo, piso, alto, color], de atrás hacia adelante.
static func _parts(center: Vector2, kind: String, variant: int) -> Array:
	var parts: Array = []
	match kind:
		"houses":
			for index: int in 2:
				var spot: Vector2 = center + Vector2((index - 0.5) * (HOUSE_SIZE.x + 6.0), 8.0)
				var roof: Color = ROOF_COLORS[(variant + index) % ROOF_COLORS.size()]
				parts.append(
					[Part.HOUSE, Rect2(spot - HOUSE_SIZE / 2.0, HOUSE_SIZE), HOUSE_HEIGHT, roof]
				)
		"midrise":
			for index: int in 2:
				var spot: Vector2 = center + Vector2((index - 0.5) * (MIDRISE_SIZE.x + 4.0), 10.0)
				var height: float = MIDRISE_HEIGHTS[(variant + index) % MIDRISE_HEIGHTS.size()]
				var color: Color = BUILDING_COLORS[(variant + index) % BUILDING_COLORS.size()]
				parts.append(
					[Part.BLOCK, Rect2(spot - MIDRISE_SIZE / 2.0, MIDRISE_SIZE), height, color]
				)
		"tower":
			var height: float = TOWER_HEIGHTS[variant % TOWER_HEIGHTS.size()]
			var color: Color = BUILDING_COLORS[variant % BUILDING_COLORS.size()]
			var spot: Vector2 = center + Vector2(0.0, 16.0)
			parts.append([Part.BLOCK, Rect2(spot - TOWER_SIZE / 2.0, TOWER_SIZE), height, color])
	return parts


static func _park(canvas: BatchCanvas, spot: Rect2) -> void:
	canvas.draw_rect(spot.grow(-4.0), LAWN_COLOR)
	var center: Vector2 = spot.get_center()
	canvas.draw_line(
		Vector2(spot.position.x + 4.0, center.y),
		Vector2(spot.end.x - 4.0, center.y),
		PATH_COLOR,
		PATH_WIDTH
	)
	canvas.draw_line(
		Vector2(center.x, spot.position.y + 4.0),
		Vector2(center.x, spot.end.y - 4.0),
		PATH_COLOR,
		PATH_WIDTH
	)
	for corner: Vector2 in [
		Vector2(0.25, 0.25), Vector2(0.75, 0.25), Vector2(0.25, 0.75), Vector2(0.75, 0.75)
	]:
		BuildingArt.draw_tree(canvas, spot.position + spot.size * corner, TREE_RADIUS, TREE_COLOR)
