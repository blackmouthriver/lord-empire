class_name CompanyLogo
extends Control
## Logo de una empresa (HU-79): figura de [founding.logos] en su color, dibujada en código. El
## dibujo estático también lo usa la sede en el mapa.

const OUTLINE: Color = Color(0.08, 0.08, 0.1)
const OUTLINE_WIDTH: float = 3.0
## Puntas de la estrella y de la corona.
const STAR_POINTS: int = 5
const STAR_INNER: float = 0.45

## Logo que muestra (índice de Founding.logos()).
var logo: int = 0:
	set(value):
		logo = value
		queue_redraw()


func _draw() -> void:
	var all: Array[Dictionary] = Founding.logos()
	if all.is_empty():
		return
	var spec: Dictionary = all[clampi(logo, 0, all.size() - 1)]
	var radius: float = minf(size.x, size.y) * 0.42
	draw_logo(self, size / 2.0, radius, str(spec["shape"]), Color.html(str(spec["color"])))


## Dibuja la figura shape de color color en canvas, centrada en center.
static func draw_logo(
	canvas: CanvasItem, center: Vector2, radius: float, shape: String, color: Color
) -> void:
	var points: PackedVector2Array = outline(shape, center, radius)
	canvas.draw_colored_polygon(points, color)
	var closed: PackedVector2Array = points.duplicate()
	closed.append(points[0])
	canvas.draw_polyline(closed, OUTLINE, OUTLINE_WIDTH)
	canvas.draw_circle(center, radius * 0.22, Color.WHITE)


## Contorno de la figura (polígono cerrado).
static func outline(shape: String, center: Vector2, radius: float) -> PackedVector2Array:
	match shape:
		"shield":
			return _scaled(
				center, radius, [[-0.8, -0.9], [0.8, -0.9], [0.8, 0.1], [0.0, 1.0], [-0.8, 0.1]]
			)
		"diamond":
			return _scaled(center, radius, [[0.0, -1.0], [0.85, 0.0], [0.0, 1.0], [-0.85, 0.0]])
		"crown":
			return _scaled(
				center,
				radius,
				[
					[-0.9, 0.7],
					[-0.9, -0.6],
					[-0.45, -0.1],
					[0.0, -0.9],
					[0.45, -0.1],
					[0.9, -0.6],
					[0.9, 0.7]
				]
			)
		"wing":
			return _scaled(
				center,
				radius,
				[[-0.9, 0.5], [-0.2, -0.9], [0.9, -0.7], [0.4, -0.2], [0.8, 0.1], [0.0, 0.8]]
			)
		"star":
			return _star(center, radius)
	return _circle(center, radius)


static func _scaled(center: Vector2, radius: float, pairs: Array) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for pair: Array in pairs:
		points.append(center + Vector2(float(pair[0]), float(pair[1])) * radius)
	return points


static func _star(center: Vector2, radius: float) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for step: int in STAR_POINTS * 2:
		var angle: float = -PI / 2.0 + PI * step / STAR_POINTS
		var reach: float = radius if step % 2 == 0 else radius * STAR_INNER
		points.append(center + Vector2(cos(angle), sin(angle)) * reach)
	return points


static func _circle(center: Vector2, radius: float) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for step: int in 24:
		var angle: float = TAU * step / 24.0
		points.append(center + Vector2(cos(angle), sin(angle)) * radius)
	return points
