class_name BatchCanvas
extends RefCounted
## Junta muchas figuras de un solo color (rectángulos, polígonos, círculos y líneas) en una
## sola lista de triángulos y la manda al dibujo de una vez. Así el mapa real no hace miles de
## llamadas de dibujo, que en celulares como el Moto G22 (Adreno) llegan a cerrar el juego.
## Se dibuja en el orden en que se agregan las figuras, igual que con CanvasItem.

## Lados de un círculo según su radio.
const MIN_CIRCLE_SIDES: int = 8
const MAX_CIRCLE_SIDES: int = 24
const PIXELS_PER_SIDE: float = 3.0
## Vértices por envío: bajo 65 536 para que los índices quepan en 16 bits en cualquier GPU.
const MAX_VERTICES: int = 60000

var _points: PackedVector2Array = PackedVector2Array()
var _colors: PackedColorArray = PackedColorArray()
var _indices: PackedInt32Array = PackedInt32Array()
## Envíos llenos que esperan a flush(): [puntos, colores, índices].
var _pending: Array = []


## Cuántos vértices lleva juntos.
func vertex_count() -> int:
	return _points.size()


## Rectángulo relleno o, con filled = false, su borde de ancho width.
func draw_rect(rect: Rect2, color: Color, filled: bool = true, width: float = 1.0) -> void:
	if filled:
		_quad(
			rect.position,
			Vector2(rect.end.x, rect.position.y),
			rect.end,
			Vector2(rect.position.x, rect.end.y),
			color
		)
		return
	var corners: PackedVector2Array = PackedVector2Array(
		[
			rect.position,
			Vector2(rect.end.x, rect.position.y),
			rect.end,
			Vector2(rect.position.x, rect.end.y),
			rect.position
		]
	)
	draw_polyline(corners, color, width)


## Polígono cualquiera (cóncavo incluido); si no se puede triangular, no dibuja nada.
func draw_colored_polygon(points: PackedVector2Array, color: Color) -> void:
	var triangles: PackedInt32Array = Geometry2D.triangulate_polygon(points)
	if triangles.is_empty():
		return
	_reserve(points.size())
	var base: int = _points.size()
	for point: Vector2 in points:
		_points.append(point)
		_colors.append(color)
	for index: int in triangles:
		_indices.append(base + index)


## Círculo relleno o, con filled = false, su borde de ancho width.
func draw_circle(
	center: Vector2, radius: float, color: Color, filled: bool = true, width: float = 1.0
) -> void:
	var sides: int = clampi(int(TAU * radius / PIXELS_PER_SIDE), MIN_CIRCLE_SIDES, MAX_CIRCLE_SIDES)
	var ring: PackedVector2Array = PackedVector2Array()
	for step: int in sides:
		var angle: float = TAU * step / sides
		ring.append(center + Vector2(cos(angle), sin(angle)) * radius)
	if not filled:
		ring.append(ring[0])
		draw_polyline(ring, color, width)
		return
	_reserve(sides + 1)
	var base: int = _points.size()
	_points.append(center)
	_colors.append(color)
	for point: Vector2 in ring:
		_points.append(point)
		_colors.append(color)
	for step: int in sides:
		_indices.append_array([base, base + 1 + step, base + 1 + (step + 1) % sides])


## Línea recta de ancho width.
func draw_line(from: Vector2, to: Vector2, color: Color, width: float = 1.0) -> void:
	var direction: Vector2 = to - from
	if direction.is_zero_approx():
		return
	var side: Vector2 = direction.normalized().orthogonal() * maxf(width, 1.0) / 2.0
	_quad(from + side, to + side, to - side, from - side, color)


## Línea quebrada de ancho width (cada tramo es un rectángulo).
func draw_polyline(points: PackedVector2Array, color: Color, width: float = 1.0) -> void:
	for index: int in range(1, points.size()):
		draw_line(points[index - 1], points[index], color, width)


## Línea punteada: trazos de largo dash separados por el mismo largo.
func draw_dashed_line(
	from: Vector2, to: Vector2, color: Color, width: float = 1.0, dash: float = 2.0
) -> void:
	var length: float = from.distance_to(to)
	if length <= 0.0 or dash <= 0.0:
		return
	var direction: Vector2 = (to - from) / length
	var at: float = 0.0
	while at < length:
		draw_line(from + direction * at, from + direction * minf(at + dash, length), color, width)
		at += dash * 2.0


## Manda todo lo juntado a canvas como listas de triángulos y queda vacío.
func flush(canvas: CanvasItem) -> void:
	_send(canvas)


func _quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, color: Color) -> void:
	_reserve(4)
	var base: int = _points.size()
	_points.append_array([a, b, c, d])
	_colors.append_array([color, color, color, color])
	_indices.append_array([base, base + 1, base + 2, base, base + 2, base + 3])


## Si con count vértices más se pasa del tope, deja lo anterior listo en un envío aparte.
func _reserve(count: int) -> void:
	if _points.size() + count > MAX_VERTICES:
		_pending.append([_points, _colors, _indices])
		_points = PackedVector2Array()
		_colors = PackedColorArray()
		_indices = PackedInt32Array()


func _send(canvas: CanvasItem) -> void:
	_pending.append([_points, _colors, _indices])
	var item: RID = canvas.get_canvas_item()
	for batch: Array in _pending:
		var indices: PackedInt32Array = batch[2]
		if not indices.is_empty():
			RenderingServer.canvas_item_add_triangle_array(item, indices, batch[0], batch[1])
	_pending.clear()
	_points = PackedVector2Array()
	_colors = PackedColorArray()
	_indices = PackedInt32Array()
