class_name LandmarkArt
extends RefCounted
## Lugares reconocibles y avenidas de la Ciudad de México en el mapa (HU-74): el bosque de
## Chapultepec con su castillo y su lago, Bellas Artes y el Zócalo, y avenidas con camellón,
## árboles y su nombre. Texturas en `assets/art/landmarks` (reemplazables por el arte de
## jhonnatan); los datos en data/city/landmarks.json.

const LAWN_COLOR: Color = Color(0.42, 0.66, 0.33)
const MEDIAN_COLOR: Color = Color(0.4, 0.62, 0.32)
const MEDIAN_WIDTH: float = 10.0
const MEDIAN_TREE_RADIUS: float = 7.0
const TREE_COLOR: Color = Color(0.25, 0.54, 0.23)
const TREE_OUTLINE: Color = Color(0.11, 0.12, 0.15)
const FOREST_TREES: int = 3
const LAKE_POINTS: int = 18
const FOREST_TREE_RADIUS: float = 13.0
const LABEL_FONT_SIZE: int = 17
const LABEL_OUTLINE: int = 5
const AVENUE_FONT_SIZE: int = 17
const AVENUE_LABEL_EVERY: int = 4
const TEXT_COLOR: Color = Color.WHITE
const OUTLINE_COLOR: Color = Color(0.05, 0.05, 0.1)


## Dibuja la manzana cell del lugar landmark: bosque o plaza y, en su primera manzana, el
## dibujo del lugar con su nombre.
static func draw_block(
	canvas: CanvasItem, inner: Rect2, cell: Vector2i, landmark: CityLandmarks.Landmark
) -> void:
	var first: bool = cell == landmark.cells[0]
	if landmark.cells.size() > 1:
		_forest(canvas, inner)
	if cell == landmark.lake:
		_lake(canvas, inner)
	if first:
		var texture: Texture2D = StreetArt.texture("landmarks/" + landmark.texture)
		if texture != null:
			canvas.draw_texture_rect(texture, inner, false)
		_label(canvas, inner, TranslationServer.translate(landmark.name_key))


## Camellón con árboles a lo largo de la avenida y su nombre cada pocas cuadras; no pasa por el
## puente del río (fila river_row).
static func draw_avenue(
	canvas: CanvasItem, layout: CityLayout, avenue: CityLandmarks.Avenue, river_row: int
) -> void:
	var count: int = layout.columns if avenue.horizontal else layout.rows
	var step: Vector2i = Vector2i(1, 0) if avenue.horizontal else Vector2i(0, 1)
	var origin: Vector2i = (
		Vector2i(0, avenue.index) if avenue.horizontal else Vector2i(avenue.index, 0)
	)
	var half_street: float = layout.street_width / 2.0
	var label: String = TranslationServer.translate(avenue.name_key)
	for index: int in count - 1:
		if not avenue.horizontal and index == river_row:
			continue
		var start: Vector2 = layout.grid_to_world(origin + step * index)
		var end: Vector2 = layout.grid_to_world(origin + step * (index + 1))
		var direction: Vector2 = (end - start).normalized()
		var from: Vector2 = start + direction * half_street
		var to: Vector2 = end - direction * half_street
		canvas.draw_line(from, to, MEDIAN_COLOR, MEDIAN_WIDTH)
		if index % AVENUE_LABEL_EVERY != 1:
			_median_tree(canvas, from.lerp(to, 0.25))
			_median_tree(canvas, from.lerp(to, 0.75))
		else:
			_avenue_label(canvas, from.lerp(to, 0.5), direction, to.distance_to(from), label)


static func _forest(canvas: CanvasItem, inner: Rect2) -> void:
	canvas.draw_rect(inner, LAWN_COLOR)
	var spacing: Vector2 = inner.size / FOREST_TREES
	for row: int in FOREST_TREES:
		for column: int in FOREST_TREES:
			var center: Vector2 = (
				inner.position + spacing * (Vector2(column, row) + Vector2(0.5, 0.5))
			)
			canvas.draw_circle(center, FOREST_TREE_RADIUS, TREE_COLOR)
			canvas.draw_circle(center, FOREST_TREE_RADIUS, TREE_OUTLINE, false, 1.5)


static func _lake(canvas: CanvasItem, inner: Rect2) -> void:
	var center: Vector2 = inner.get_center()
	var points: PackedVector2Array = PackedVector2Array()
	for step: int in LAKE_POINTS:
		var angle: float = TAU * step / LAKE_POINTS
		var wobble: float = 1.0 + 0.12 * sin(angle * 3.0)
		points.append(center + Vector2(cos(angle), sin(angle)) * inner.size * 0.4 * wobble)
	canvas.draw_colored_polygon(points, TerrainArt.WATER_COLOR)
	canvas.draw_line(
		center - Vector2(18.0, 6.0), center + Vector2(10.0, -6.0), TerrainArt.WATER_LIGHT, 3.0
	)


static func _median_tree(canvas: CanvasItem, center: Vector2) -> void:
	canvas.draw_circle(center, MEDIAN_TREE_RADIUS, TREE_COLOR)
	canvas.draw_circle(center, MEDIAN_TREE_RADIUS, TREE_OUTLINE, false, 1.5)


static func _label(canvas: CanvasItem, inner: Rect2, text: String) -> void:
	var font: Font = ThemeDB.fallback_font
	var at: Vector2 = Vector2(inner.position.x, inner.end.y - 4.0)
	var align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER
	canvas.draw_string_outline(
		font, at, text, align, inner.size.x, LABEL_FONT_SIZE, LABEL_OUTLINE, OUTLINE_COLOR
	)
	canvas.draw_string(font, at, text, align, inner.size.x, LABEL_FONT_SIZE, TEXT_COLOR)


static func _avenue_label(
	canvas: CanvasItem, center: Vector2, direction: Vector2, width: float, text: String
) -> void:
	var font: Font = ThemeDB.fallback_font
	canvas.draw_set_transform(center, direction.angle())
	var at: Vector2 = Vector2(-width / 2.0, AVENUE_FONT_SIZE / 3.0)
	var align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER
	canvas.draw_string_outline(
		font, at, text, align, width, AVENUE_FONT_SIZE, LABEL_OUTLINE, OUTLINE_COLOR
	)
	canvas.draw_string(font, at, text, align, width, AVENUE_FONT_SIZE, TEXT_COLOR)
	canvas.draw_set_transform(Vector2.ZERO)
