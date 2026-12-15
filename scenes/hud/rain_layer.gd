class_name RainLayer
extends Control
## Lluvia en pantalla (HU-24): gotas con partículas de CPU (el renderizador Compatibility del
## Moto G22 no usa las de GPU) y un tono azul oscuro. Solo dibuja: escucha weather_changed.

const DROP_COUNT: int = 140
const DROP_SIZE: Vector2i = Vector2i(2, 18)
const DROP_COLOR: Color = Color(0.75, 0.85, 1.0, 0.6)
const DROP_LIFETIME_S: float = 0.9
const DROP_SPEED: float = 1400.0
## Inclinación de la lluvia (viento) en píxeles por segundo hacia la izquierda.
const DROP_WIND: float = -160.0
const TINT_COLOR: Color = Color(0.05, 0.08, 0.2, 0.25)

var _tint: ColorRect
var _drops: CPUParticles2D


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_tint = ColorRect.new()
	_tint.color = TINT_COLOR
	_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tint.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_tint)
	_drops = _build_drops()
	add_child(_drops)
	EventBus.weather_changed.connect(func(raining: bool, _rush: bool) -> void: _show_rain(raining))
	resized.connect(_fit_emitter)
	var state: WeatherState = Weather.state()
	_show_rain(state != null and state.raining)


func _build_drops() -> CPUParticles2D:
	var drops: CPUParticles2D = CPUParticles2D.new()
	var image: Image = Image.create(DROP_SIZE.x, DROP_SIZE.y, false, Image.FORMAT_RGBA8)
	image.fill(DROP_COLOR)
	drops.texture = ImageTexture.create_from_image(image)
	drops.amount = DROP_COUNT
	drops.lifetime = DROP_LIFETIME_S
	drops.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	drops.direction = Vector2(DROP_WIND, DROP_SPEED).normalized()
	drops.spread = 0.0
	drops.gravity = Vector2.ZERO
	drops.initial_velocity_min = DROP_SPEED
	drops.initial_velocity_max = DROP_SPEED * 1.2
	drops.particle_flag_align_y = true
	drops.emitting = false
	return drops


func _fit_emitter() -> void:
	_drops.position = Vector2(size.x / 2.0, -DROP_SIZE.y)
	_drops.emission_rect_extents = Vector2(size.x / 2.0 + 100.0, 1.0)


func _show_rain(raining: bool) -> void:
	_fit_emitter()
	_tint.visible = raining
	_drops.visible = raining
	_drops.emitting = raining
