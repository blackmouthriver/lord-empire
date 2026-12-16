class_name TerrainArt
extends RefCounted
## Suelo de la ciudad (HU-74): la orilla irregular de la mancha urbana sobre los cerros, el río
## con sus puentes y las glorietas. Se dibuja sobre CityMapView; datos en
## data/city/landmarks.json.

const HILLS_COLOR: Color = Color(0.47, 0.6, 0.38)
const HILL_SHADE: Color = Color(0.41, 0.54, 0.33)
const CITY_GROUND: Color = Color(0.36, 0.55, 0.32)
## Cuánto sale la orilla de la ciudad desde las intersecciones del borde, y cuánto ondula.
const BORDER_OUT: float = 70.0
const BORDER_WAVE: float = 22.0
const HILL_COUNT: int = 14
const HILL_RADIUS: float = 70.0
const WATER_COLOR: Color = Color(0.32, 0.62, 0.86)
const WATER_LIGHT: Color = Color(0.55, 0.78, 0.95)
const BRIDGE_COLOR: Color = Color(0.55, 0.52, 0.5)
const RAIL_COLOR: Color = Color(0.92, 0.9, 0.85)
const RAIL_WIDTH: float = 4.0
const GLORIETA_RADIUS_RATIO: float = 1.7
const GLORIETA_ROAD: Color = Color(0.3, 0.31, 0.35)
const LABEL_FONT_SIZE: int = 18
const LABEL_OUTLINE: int = 5
const OUTLINE_COLOR: Color = Color(0.05, 0.05, 0.1)


## Cerros alrededor y la mancha de la ciudad con su orilla irregular.
static func draw_ground(canvas: CanvasItem, layout: CityLayout) -> void:
	var rect: Rect2 = layout.map_rect()
	canvas.draw_rect(rect, HILLS_COLOR)
	for index: int in HILL_COUNT:
		var spot: Vector2 = (
			rect.position
			+ rect.size * Vector2(fposmod(index * 0.618, 1.0), fposmod(index * 0.382 + 0.1, 1.0))
		)
		canvas.draw_circle(spot, HILL_RADIUS, HILL_SHADE)
	canvas.draw_colored_polygon(border(layout), CITY_GROUND)


## Polígono de la orilla de la ciudad: las intersecciones del borde, empujadas hacia afuera con
## una onda para que no se vea como un rectángulo.
static func border(layout: CityLayout) -> PackedVector2Array:
	var ring: Array[Vector2i] = []
	for x: int in layout.columns:
		ring.append(Vector2i(x, 0))
	for y: int in range(1, layout.rows):
		ring.append(Vector2i(layout.columns - 1, y))
	for x: int in range(layout.columns - 2, -1, -1):
		ring.append(Vector2i(x, layout.rows - 1))
	for y: int in range(layout.rows - 2, 0, -1):
		ring.append(Vector2i(0, y))
	var center: Vector2 = layout.map_rect().get_center()
	var points: PackedVector2Array = PackedVector2Array()
	for index: int in ring.size():
		var at: Vector2 = layout.grid_to_world(ring[index])
		var out: Vector2 = _outward(ring[index], layout, at - center)
		points.append(at + out * (BORDER_OUT + BORDER_WAVE * sin(index * 1.7)))
	return points


## Agua en la fila del río, con brillos y su nombre.
static func draw_river(canvas: CanvasItem, layout: CityLayout, landmarks: CityLandmarks) -> void:
	if landmarks.river_row == CityLandmarks.NO_INDEX:
		return
	var row: int = landmarks.river_row
	for x: int in layout.columns - 1:
		var quad: PackedVector2Array = layout.block_quad(Vector2i(x, row))
		canvas.draw_colored_polygon(quad, WATER_COLOR)
		var left: Vector2 = (quad[0] + quad[3]) / 2.0
		var right: Vector2 = (quad[1] + quad[2]) / 2.0
		canvas.draw_line(left.lerp(right, 0.15), left.lerp(right, 0.45), WATER_LIGHT, 3.0)
	var middle: Vector2 = layout.grid_point(Vector2(layout.columns / 2.0, row + 0.5))
	_label(canvas, middle, TranslationServer.translate(landmarks.river_name_key))


## Las calles que cruzan el río se dibujan como puentes con barandal.
static func draw_bridges(canvas: CanvasItem, layout: CityLayout, landmarks: CityLandmarks) -> void:
	if landmarks.river_row == CityLandmarks.NO_INDEX:
		return
	var half: float = layout.street_width / 2.0
	for x: int in layout.columns:
		var start: Vector2 = layout.grid_to_world(Vector2i(x, landmarks.river_row))
		var end: Vector2 = layout.grid_to_world(Vector2i(x, landmarks.river_row + 1))
		var direction: Vector2 = (end - start).normalized()
		var side: Vector2 = direction.orthogonal() * half
		var from: Vector2 = start + direction * half
		var to: Vector2 = end - direction * half
		canvas.draw_line(from, to, BRIDGE_COLOR, layout.street_width)
		canvas.draw_line(from + side, to + side, RAIL_COLOR, RAIL_WIDTH)
		canvas.draw_line(from - side, to - side, RAIL_COLOR, RAIL_WIDTH)


## Glorietas: anillo de calle con el monumento en medio y su nombre.
static func draw_glorietas(
	canvas: CanvasItem, layout: CityLayout, landmarks: CityLandmarks
) -> void:
	for glorieta: CityLandmarks.Glorieta in landmarks.glorietas():
		var center: Vector2 = layout.grid_to_world(glorieta.cell)
		var radius: float = layout.street_width * GLORIETA_RADIUS_RATIO
		canvas.draw_circle(center, radius, GLORIETA_ROAD)
		var texture: Texture2D = StreetArt.texture("landmarks/" + glorieta.texture)
		var size: Vector2 = Vector2(radius, radius) * 1.5
		if texture != null:
			canvas.draw_texture_rect(texture, Rect2(center - size / 2.0, size), false)
		var below: Vector2 = center + Vector2(0.0, radius + LABEL_FONT_SIZE)
		_label(canvas, below, TranslationServer.translate(glorieta.name_key))


static func _outward(cell: Vector2i, layout: CityLayout, fallback: Vector2) -> Vector2:
	var out: Vector2 = Vector2.ZERO
	if cell.x == 0:
		out.x = -1.0
	elif cell.x == layout.columns - 1:
		out.x = 1.0
	if cell.y == 0:
		out.y = -1.0
	elif cell.y == layout.rows - 1:
		out.y = 1.0
	return out.normalized() if out != Vector2.ZERO else fallback.normalized()


static func _label(canvas: CanvasItem, center: Vector2, text: String) -> void:
	var font: Font = ThemeDB.fallback_font
	var width: float = font.get_string_size(text, 0, -1, LABEL_FONT_SIZE).x
	var at: Vector2 = center + Vector2(-width / 2.0, LABEL_FONT_SIZE / 3.0)
	var align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT
	canvas.draw_string_outline(
		font, at, text, align, -1, LABEL_FONT_SIZE, LABEL_OUTLINE, OUTLINE_COLOR
	)
	canvas.draw_string(font, at, text, align, -1, LABEL_FONT_SIZE, Color.WHITE)
