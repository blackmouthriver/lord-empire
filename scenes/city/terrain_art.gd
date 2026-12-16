class_name TerrainArt
extends RefCounted
## Suelo de la ciudad (HU-74): el color de la mancha urbana, los parques y el agua del mapa
## real (polígonos de OpenStreetMap, ya proyectados en data/maps/). Se dibuja sobre los pedazos
## de CityMapView.

const CITY_GROUND: Color = Color(0.86, 0.84, 0.78)
const PARK_COLOR: Color = Color(0.48, 0.72, 0.38)
const PARK_EDGE: Color = Color(0.36, 0.58, 0.3)
const WATER_COLOR: Color = Color(0.32, 0.62, 0.86)
const WATER_LIGHT: Color = Color(0.55, 0.78, 0.95)
const EDGE_WIDTH: float = 3.0


## Suelo de toda el área area.
static func draw_ground(canvas: CanvasItem, area: Rect2) -> void:
	canvas.draw_rect(area, CITY_GROUND)


## Parque relleno de verde con su borde.
static func draw_park(canvas: CanvasItem, shape: PackedVector2Array) -> void:
	fill(canvas, shape, PARK_COLOR)
	_outline(canvas, shape, PARK_EDGE)


## Lago o río relleno de azul con un borde claro.
static func draw_water(canvas: CanvasItem, shape: PackedVector2Array) -> void:
	fill(canvas, shape, WATER_COLOR)
	_outline(canvas, shape, WATER_LIGHT)


## Rellena un polígono cualquiera (cóncavo incluido); si no se puede triangular, no dibuja nada.
static func fill(canvas: CanvasItem, shape: PackedVector2Array, color: Color) -> void:
	var indices: PackedInt32Array = Geometry2D.triangulate_polygon(shape)
	if indices.is_empty():
		return
	var colors: PackedColorArray = PackedColorArray()
	colors.resize(shape.size())
	colors.fill(color)
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), indices, shape, colors)


## Rectángulo que encierra un polígono.
static func bounds(shape: PackedVector2Array) -> Rect2:
	var rect: Rect2 = Rect2(shape[0], Vector2.ZERO)
	for point: Vector2 in shape:
		rect = rect.expand(point)
	return rect


static func _outline(canvas: CanvasItem, shape: PackedVector2Array, color: Color) -> void:
	var closed: PackedVector2Array = shape.duplicate()
	closed.append(shape[0])
	canvas.draw_polyline(closed, color, EDGE_WIDTH)
