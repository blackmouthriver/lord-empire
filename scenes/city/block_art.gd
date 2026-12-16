class_name BlockArt
extends RefCounted
## Relleno de la ciudad (HU-76, HU-74): en cada lote libre del mapa va un grupo de casas con
## techos de colores, edificios medianos, una torre, un parque o un árbol, según lo que diga el
## mapa. Texturas en `assets/art/buildings` (reemplazables por el arte de jhonnatan).

const LOT_SIZE: Vector2 = Vector2(64.0, 64.0)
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
const TREE_SIZE: Vector2 = Vector2(26.0, 26.0)
const PATH_WIDTH: float = 6.0


## Dibuja el lote de tipo kind ("houses", "midrise", "tower", "park", "tree") con centro en
## center; variant cambia colores para que no se vean todos iguales.
static func draw_lot(canvas: CanvasItem, center: Vector2, kind: String, variant: int) -> void:
	var spot: Rect2 = Rect2(center - LOT_SIZE / 2.0, LOT_SIZE)
	match kind:
		"houses":
			_houses(canvas, spot, variant)
		"midrise":
			_midrise(canvas, spot, variant)
		"tower":
			canvas.draw_texture_rect(StreetArt.texture("buildings/tower"), spot.grow(-6.0), false)
		"park":
			_park(canvas, spot)
		_:
			_tree(canvas, center - TREE_SIZE / 2.0)


static func _houses(canvas: CanvasItem, spot: Rect2, variant: int) -> void:
	var half: Vector2 = spot.size / 2.0
	for index: int in 4:
		var house: Rect2 = Rect2(spot.position + half * Vector2(index % 2, index / 2), half).grow(
			-2.0
		)
		var roof: Color = ROOF_COLORS[(variant + index) % ROOF_COLORS.size()]
		canvas.draw_texture_rect(StreetArt.texture("buildings/house_roof"), house, false, roof)
		canvas.draw_texture_rect(StreetArt.texture("buildings/house_front"), house, false)


static func _midrise(canvas: CanvasItem, spot: Rect2, variant: int) -> void:
	var half: Vector2 = Vector2(spot.size.x / 2.0, spot.size.y)
	for index: int in 2:
		var part: Rect2 = Rect2(spot.position + Vector2(half.x * index, 0.0), half).grow(-2.0)
		var tint: Color = BUILDING_TINTS[(variant + index) % BUILDING_TINTS.size()]
		canvas.draw_texture_rect(StreetArt.texture("buildings/midrise"), part, false, tint)


static func _park(canvas: CanvasItem, spot: Rect2) -> void:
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
		_tree(canvas, spot.position + spot.size * corner - TREE_SIZE / 2.0)


static func _tree(canvas: CanvasItem, top_left: Vector2) -> void:
	canvas.draw_texture_rect(StreetArt.texture("buildings/tree"), Rect2(top_left, TREE_SIZE), false)
