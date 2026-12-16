class_name LandmarkArt
extends RefCounted
## Lugares reconocibles de la ciudad (HU-74): el castillo de Chapultepec, Bellas Artes, el
## Zócalo y las glorietas con monumento (el Ángel), y los nombres reales de las calles. Texturas
## en `assets/art/landmarks` (reemplazables por el arte de jhonnatan); los puntos vienen del
## mapa (data/maps/).

const LABEL_FONT_SIZE: int = 22
const LABEL_OUTLINE: int = 6
const STREET_FONT_SIZE: int = 15
const STREET_OUTLINE: int = 4
const TEXT_COLOR: Color = Color.WHITE
const OUTLINE_COLOR: Color = Color(0.05, 0.05, 0.1)
const STREET_TEXT_COLOR: Color = Color(0.15, 0.15, 0.18)
const STREET_TEXT_OUTLINE: Color = Color(1.0, 1.0, 1.0, 0.9)
const PLAZA_COLOR: Color = Color(0.9, 0.86, 0.74)
const GLORIETA_LAWN: Color = Color(0.45, 0.68, 0.36)
## La glorieta es un círculo de calle un poco más ancho que el monumento.
const GLORIETA_ROAD_RATIO: float = 1.5
const GLORIETA_LAWN_RATIO: float = 0.95


## Dibuja el lugar famoso con su plaza y su nombre abajo.
static func draw_landmark(canvas: CanvasItem, landmark: CityLandmarks.Landmark) -> void:
	var box: Rect2 = Rect2(
		landmark.at - Vector2.ONE * landmark.size / 2.0, Vector2.ONE * landmark.size
	)
	canvas.draw_circle(landmark.at, landmark.size * 0.55, PLAZA_COLOR)
	var texture: Texture2D = StreetArt.texture("landmarks/" + landmark.texture)
	if texture != null:
		canvas.draw_texture_rect(texture, box, false)
	var label_at: Vector2 = Vector2(box.position.x - box.size.x, box.end.y + LABEL_FONT_SIZE)
	_label(canvas, label_at, box.size.x * 3.0, TranslationServer.translate(landmark.name_key))


## Glorieta: anillo de calle, pasto y el monumento en medio.
static func draw_glorieta(
	canvas: CanvasItem, glorieta: CityLandmarks.Landmark, road: Color
) -> void:
	var radius: float = (
		glorieta.size * GLORIETA_ROAD_RATIO / 2.0 + CityMapView.road_width("primary") / 2.0
	)
	canvas.draw_circle(glorieta.at, radius, road)
	canvas.draw_circle(glorieta.at, glorieta.size * GLORIETA_LAWN_RATIO, GLORIETA_LAWN)
	var texture: Texture2D = StreetArt.texture("landmarks/" + glorieta.texture)
	if texture != null:
		var box: Rect2 = Rect2(
			glorieta.at - Vector2.ONE * glorieta.size / 2.0, Vector2.ONE * glorieta.size
		)
		canvas.draw_texture_rect(texture, box, false)


## Nombre de una calle a lo largo de su tramo más largo, derecho para que se lea.
static func draw_street_name(canvas: CanvasItem, from: Vector2, to: Vector2, text: String) -> void:
	var direction: Vector2 = to - from
	if direction.x < 0.0:
		direction = -direction
	var width: float = from.distance_to(to)
	var font: Font = ThemeDB.fallback_font
	canvas.draw_set_transform((from + to) / 2.0, direction.angle())
	var at: Vector2 = Vector2(-width / 2.0, STREET_FONT_SIZE / 3.0)
	var align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER
	canvas.draw_string_outline(
		font, at, text, align, width, STREET_FONT_SIZE, STREET_OUTLINE, STREET_TEXT_OUTLINE
	)
	canvas.draw_string(font, at, text, align, width, STREET_FONT_SIZE, STREET_TEXT_COLOR)
	canvas.draw_set_transform(Vector2.ZERO)


static func _label(canvas: CanvasItem, at: Vector2, width: float, text: String) -> void:
	var font: Font = ThemeDB.fallback_font
	var align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER
	canvas.draw_string_outline(
		font, at, text, align, width, LABEL_FONT_SIZE, LABEL_OUTLINE, OUTLINE_COLOR
	)
	canvas.draw_string(font, at, text, align, width, LABEL_FONT_SIZE, TEXT_COLOR)
