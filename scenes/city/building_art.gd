class_name BuildingArt
extends RefCounted
## Edificios con volumen (HU-74, pedido de jhonnatan): vista desde arriba con un poco de
## perspectiva, como la referencia de ciudad. Cada edificio tiene sombra hacia abajo a la
## derecha, la fachada del frente con ventanas y el techo arriba, corrido hacia arriba según
## su altura.

## Cuánto sube el techo por cada unidad de altura (el frente se ve de esta altura).
const LIFT: float = 0.55
## Hacia dónde cae la sombra por cada unidad de altura.
const SHADOW_DIRECTION: Vector2 = Vector2(0.45, 0.2)
const SHADOW_COLOR: Color = Color(0.0, 0.0, 0.05, 0.22)
const OUTLINE_COLOR: Color = Color(0.11, 0.12, 0.15)
const OUTLINE_WIDTH: float = 1.5
const WINDOW_COLOR: Color = Color(0.55, 0.78, 0.95)
const WINDOW_SIZE: Vector2 = Vector2(4.0, 4.0)
const WINDOW_STEP: Vector2 = Vector2(8.0, 8.0)
## La fachada es el color del techo un poco más oscuro.
const WALL_DARKEN: float = 0.28
const ROOF_TRIM: Color = Color(1.0, 1.0, 1.0, 0.35)
## Caja de aire acondicionado en los techos planos.
const ROOF_BOX: Vector2 = Vector2(9.0, 7.0)


## Sombra de un edificio de alto height sobre el piso footprint. Se dibuja antes que todos
## los edificios de la zona para que ninguna sombra tape un techo.
static func draw_shadow(canvas: BatchCanvas, footprint: Rect2, height: float) -> void:
	var offset: Vector2 = SHADOW_DIRECTION * height
	var points: PackedVector2Array = PackedVector2Array(
		[
			footprint.position + Vector2(footprint.size.x, 0.0),
			footprint.position + Vector2(footprint.size.x, 0.0) + offset,
			footprint.end + offset,
			Vector2(footprint.position.x, footprint.end.y) + offset,
			Vector2(footprint.position.x, footprint.end.y),
			footprint.end,
		]
	)
	canvas.draw_colored_polygon(points, SHADOW_COLOR)


## Bloque de techo plano: fachada con ventanas y techo de color roof con borde.
static func draw_block(canvas: BatchCanvas, footprint: Rect2, height: float, roof: Color) -> void:
	var lift: float = height * LIFT
	var top: Rect2 = Rect2(footprint.position - Vector2(0.0, lift), footprint.size)
	var wall: Rect2 = Rect2(
		Vector2(footprint.position.x, top.end.y), Vector2(footprint.size.x, lift)
	)
	canvas.draw_rect(wall, roof.darkened(WALL_DARKEN))
	_windows(canvas, wall)
	canvas.draw_rect(wall, OUTLINE_COLOR, false, OUTLINE_WIDTH)
	canvas.draw_rect(top, roof)
	canvas.draw_rect(top.grow(-3.0), ROOF_TRIM, false, 1.0)
	if top.size.x > ROOF_BOX.x * 2.0 and top.size.y > ROOF_BOX.y * 2.0:
		var box: Rect2 = Rect2(top.end - ROOF_BOX - Vector2(5.0, 5.0), ROOF_BOX)
		canvas.draw_rect(box, roof.darkened(0.15))
		canvas.draw_rect(box, OUTLINE_COLOR, false, 1.0)
	canvas.draw_rect(top, OUTLINE_COLOR, false, OUTLINE_WIDTH)


## Casa con techo de dos aguas: fachada clara con puerta y techo de color roof con su cumbrera.
static func draw_house(canvas: BatchCanvas, footprint: Rect2, height: float, roof: Color) -> void:
	var lift: float = height * LIFT
	var eave: float = footprint.end.y - lift
	var wall: Rect2 = Rect2(Vector2(footprint.position.x, eave), Vector2(footprint.size.x, lift))
	canvas.draw_rect(wall, Color(0.96, 0.92, 0.84))
	var door: Vector2 = Vector2(wall.get_center().x - 2.0, wall.end.y - lift * 0.6)
	canvas.draw_rect(Rect2(door, Vector2(4.0, lift * 0.6)), Color(0.42, 0.27, 0.16))
	canvas.draw_rect(wall, OUTLINE_COLOR, false, OUTLINE_WIDTH)
	var top: float = footprint.position.y - lift
	var ridge: float = (top + eave) / 2.0
	var left: float = footprint.position.x
	var right: float = footprint.end.x
	var back: PackedVector2Array = [
		Vector2(left, top), Vector2(right, top), Vector2(right, ridge), Vector2(left, ridge)
	]
	var front: PackedVector2Array = [
		Vector2(left, ridge), Vector2(right, ridge), Vector2(right, eave), Vector2(left, eave)
	]
	canvas.draw_colored_polygon(back, roof.darkened(0.15))
	canvas.draw_colored_polygon(front, roof.lightened(0.08))
	canvas.draw_line(Vector2(left, ridge), Vector2(right, ridge), OUTLINE_COLOR, 1.0)
	canvas.draw_rect(
		Rect2(left, top, right - left, eave - top), OUTLINE_COLOR, false, OUTLINE_WIDTH
	)


## Árbol redondo con sombra.
static func draw_tree(canvas: BatchCanvas, center: Vector2, radius: float, color: Color) -> void:
	canvas.draw_circle(center + Vector2(radius * 0.35, radius * 0.25), radius, SHADOW_COLOR)
	canvas.draw_circle(center, radius, color)
	canvas.draw_circle(center - Vector2(radius, radius) * 0.3, radius * 0.45, color.lightened(0.18))
	canvas.draw_circle(center, radius, OUTLINE_COLOR, false, 1.0)


static func _windows(canvas: BatchCanvas, wall: Rect2) -> void:
	var inner: Rect2 = wall.grow(-3.0)
	if inner.size.y < WINDOW_SIZE.y or inner.size.x < WINDOW_SIZE.x:
		return
	var y: float = inner.position.y
	while y + WINDOW_SIZE.y <= inner.end.y:
		var x: float = inner.position.x
		while x + WINDOW_SIZE.x <= inner.end.x:
			canvas.draw_rect(Rect2(Vector2(x, y), WINDOW_SIZE), WINDOW_COLOR)
			x += WINDOW_STEP.x
		y += WINDOW_STEP.y
