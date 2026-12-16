class_name BlockArt
extends RefCounted
## Relleno de las manzanas (HU-76): cada manzana libre es una colonia de casas con techos de
## colores, edificios medianos, una torre o un parque, elegido sin azar a partir de su
## posición para que el mapa se vea igual siempre. Las manzanas con negocio, casa, propiedad,
## sede o gasolinera quedan con pasto y árboles para no tapar esos edificios. Texturas en
## `assets/art/buildings` (reemplazables por el arte de jhonnatan).

enum Kind { HOUSES, MIDRISE, TOWER, PARK }

const KINDS: Array[Kind] = [
	Kind.HOUSES, Kind.MIDRISE, Kind.HOUSES, Kind.PARK, Kind.MIDRISE, Kind.TOWER
]
const SIDEWALK_COLOR: Color = Color(0.84, 0.82, 0.76)
const LAWN_COLOR: Color = Color(0.45, 0.68, 0.36)
const PATH_COLOR: Color = Color(0.86, 0.8, 0.62)
const ROOF_COLORS: Array[Color] = [
	Color(0.85, 0.36, 0.3),
	Color(0.36, 0.5, 0.78),
	Color(0.92, 0.6, 0.3),
	Color(0.55, 0.42, 0.7),
	Color(0.4, 0.62, 0.45),
]
const BUILDING_TINTS: Array[Color] = [
	Color(1.0, 0.95, 0.85),
	Color(0.85, 0.92, 1.0),
	Color(1.0, 0.86, 0.8),
	Color(0.9, 0.95, 0.85),
]
const SIDEWALK: float = 8.0
## Cuánto del color de la colonia toma la acera (HU-74).
const TINT_WEIGHT: float = 0.35
const TREE_SIZE: Vector2 = Vector2(26.0, 26.0)
const PATH_WIDTH: float = 8.0
const FOUNTAIN_RADIUS: float = 14.0


## Tipo de relleno de la manzana en la celda cell (siempre el mismo para la misma celda).
static func kind_for(cell: Vector2i) -> Kind:
	return KINDS[absi(cell.x * 7 + cell.y * 13) % KINDS.size()]


## Dibuja la manzana de la celda cell con forma quad (sus cuatro esquinas) y el rectángulo
## rect que cabe adentro: acera teñida con el color de su colonia (tint), pasto y, si está
## libre, su relleno; si no, un árbol.
static func draw_block(
	canvas: CanvasItem,
	quad: PackedVector2Array,
	rect: Rect2,
	cell: Vector2i,
	occupied: bool,
	tint: Color
) -> void:
	canvas.draw_colored_polygon(quad, SIDEWALK_COLOR.lerp(tint, TINT_WEIGHT))
	for lawn: PackedVector2Array in Geometry2D.offset_polygon(quad, -SIDEWALK):
		canvas.draw_colored_polygon(lawn, LAWN_COLOR)
	var inner: Rect2 = rect.grow(-SIDEWALK)
	if occupied:
		_tree(canvas, inner.position + Vector2(0.0, inner.size.y - TREE_SIZE.y))
		return
	var variant: int = absi(cell.x * 3 + cell.y * 5)
	match kind_for(cell):
		Kind.HOUSES:
			_houses(canvas, inner, variant)
		Kind.MIDRISE:
			_midrise(canvas, inner, variant)
		Kind.TOWER:
			_tower(canvas, inner)
		Kind.PARK:
			_park(canvas, inner)


static func _houses(canvas: CanvasItem, inner: Rect2, variant: int) -> void:
	canvas.draw_rect(inner, LAWN_COLOR)
	var half: Vector2 = inner.size / 2.0
	for index: int in 4:
		var cell: Rect2 = Rect2(inner.position + half * Vector2(index % 2, index / 2), half)
		var house: Rect2 = cell.grow(-4.0)
		var roof: Color = ROOF_COLORS[(variant + index) % ROOF_COLORS.size()]
		canvas.draw_texture_rect(StreetArt.texture("buildings/house_roof"), house, false, roof)
		canvas.draw_texture_rect(StreetArt.texture("buildings/house_front"), house, false)


static func _midrise(canvas: CanvasItem, inner: Rect2, variant: int) -> void:
	var half: Vector2 = Vector2(inner.size.x / 2.0, inner.size.y)
	for index: int in 2:
		var spot: Rect2 = Rect2(inner.position + Vector2(half.x * index, 0.0), half).grow(-3.0)
		var tint: Color = BUILDING_TINTS[(variant + index) % BUILDING_TINTS.size()]
		canvas.draw_texture_rect(StreetArt.texture("buildings/midrise"), spot, false, tint)


static func _tower(canvas: CanvasItem, inner: Rect2) -> void:
	canvas.draw_rect(inner, LAWN_COLOR)
	var width: float = inner.size.x * 0.6
	var left: Vector2 = inner.position + Vector2((inner.size.x - width) / 2.0, 0.0)
	var spot: Rect2 = Rect2(left, Vector2(width, inner.size.y))
	canvas.draw_texture_rect(StreetArt.texture("buildings/tower"), spot, false)
	_tree(canvas, inner.position + Vector2(0.0, inner.size.y - TREE_SIZE.y))
	_tree(canvas, inner.end - TREE_SIZE)


static func _park(canvas: CanvasItem, inner: Rect2) -> void:
	canvas.draw_rect(inner, LAWN_COLOR)
	var center: Vector2 = inner.get_center()
	var west: Vector2 = Vector2(inner.position.x, center.y)
	var north: Vector2 = Vector2(center.x, inner.position.y)
	canvas.draw_line(west, Vector2(inner.end.x, center.y), PATH_COLOR, PATH_WIDTH)
	canvas.draw_line(north, Vector2(center.x, inner.end.y), PATH_COLOR, PATH_WIDTH)
	canvas.draw_circle(center, FOUNTAIN_RADIUS, PATH_COLOR)
	var quarter: Vector2 = inner.size / 4.0
	for corner: Vector2 in [Vector2(1, 1), Vector2(3, 1), Vector2(1, 3), Vector2(3, 3)]:
		_tree(canvas, inner.position + quarter * corner - TREE_SIZE / 2.0)


static func _tree(canvas: CanvasItem, top_left: Vector2) -> void:
	canvas.draw_texture_rect(StreetArt.texture("buildings/tree"), Rect2(top_left, TREE_SIZE), false)
