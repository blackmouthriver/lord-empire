class_name StreetArt
extends RefCounted
## Dibujos de la calle compartidos por las capas del mapa (HU-75): carros vistos desde arriba
## (carrocería blanca que se tiñe del color de cada empresa, detalles sin teñir y adornos de
## taxi) y pasajeros que saludan esperando el taxi. Las texturas están en `assets/art/` para
## que jhonnatan las reemplace por su arte sin tocar la lógica.

## Tamaño del carro en el mapa (mira hacia arriba; se gira con draw_set_transform).
const CAR_SIZE: Vector2 = Vector2(36.0, 63.0)
## Tamaño del pasajero; sus pies quedan en el punto del pedido.
const PASSENGER_SIZE: Vector2 = Vector2(40.0, 60.0)
const BUBBLE_SIZE: Vector2 = Vector2(36.0, 33.0)
## Veces por segundo que el pasajero cambia de brazo al saludar.
const WAVE_HZ: float = 2.5
const LOGO_FONT_SIZE: int = 18
const LOGO_COLOR: Color = Color(1.0, 1.0, 1.0)
const LOGO_OUTLINE: Color = Color(0.1, 0.1, 0.12)
const SHAPES: Array[String] = ["compact", "sedan", "executive"]
const DEFAULT_SHAPE: String = "sedan"

static var _textures: Dictionary[String, Texture2D] = {}


## Forma del carro car_id según `[car_art.shapes]`; sedán si no está.
static func shape_for(car_id: String) -> String:
	var shapes: Variant = Config.get_section("car_art").get("shapes", {})
	var shape: String = str(shapes.get(car_id, DEFAULT_SHAPE)) if shapes is Dictionary else ""
	return shape if SHAPES.has(shape) else DEFAULT_SHAPE


## Dibuja un carro en canvas, centrado en el origen actual (usar draw_set_transform antes).
## taxi agrega el letrero del techo y la franja de cuadros; logo es una letra en el techo.
static func draw_car(
	canvas: CanvasItem, color: Color, shape: String, taxi: bool = true, logo: String = ""
) -> void:
	var rect: Rect2 = Rect2(-CAR_SIZE / 2.0, CAR_SIZE)
	canvas.draw_texture_rect(texture("cars/body_%s" % shape), rect, false, color)
	canvas.draw_texture_rect(texture("cars/detail_%s" % shape), rect, false)
	if taxi:
		canvas.draw_texture_rect(texture("cars/taxi_trim"), rect, false)
	if not logo.is_empty():
		var font: Font = ThemeDB.fallback_font
		var at: Vector2 = Vector2(-CAR_SIZE.x / 2.0, LOGO_FONT_SIZE * 0.2)
		var align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER
		canvas.draw_string_outline(
			font, at, logo, align, CAR_SIZE.x, LOGO_FONT_SIZE, 5, LOGO_OUTLINE
		)
		canvas.draw_string(font, at, logo, align, CAR_SIZE.x, LOGO_FONT_SIZE, LOGO_COLOR)


## Dibuja un pasajero con los pies en feet, camisa del color shirt, saludando según seconds.
static func draw_passenger(
	canvas: CanvasItem, feet: Vector2, shirt: Color, seconds: float, bubble: bool = true
) -> void:
	var rect: Rect2 = Rect2(
		feet - Vector2(PASSENGER_SIZE.x / 2.0, PASSENGER_SIZE.y), PASSENGER_SIZE
	)
	canvas.draw_texture_rect(texture("people/passenger_base"), rect, false)
	canvas.draw_texture_rect(texture("people/passenger_shirt"), rect, false, shirt)
	var frame: String = "a" if wave_frame(seconds) == 0 else "b"
	canvas.draw_texture_rect(texture("people/passenger_top_" + frame), rect, false)
	if bubble:
		var corner: Vector2 = rect.position + Vector2(PASSENGER_SIZE.x * 0.55, -BUBBLE_SIZE.y)
		canvas.draw_texture_rect(texture("people/bubble_taxi"), Rect2(corner, BUBBLE_SIZE), false)


## Cuadro de la animación de saludo (0 o 1) en el segundo seconds.
static func wave_frame(seconds: float) -> int:
	return int(floor(seconds * WAVE_HZ)) % 2


## Textura de `assets/art/<name>.svg`, cargada una sola vez.
static func texture(name: String) -> Texture2D:
	if not _textures.has(name):
		_textures[name] = load("res://assets/art/%s.svg" % name) as Texture2D
	return _textures[name]
