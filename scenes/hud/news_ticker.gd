class_name NewsTicker
extends Control
## Cinta del noticiero abajo de la pantalla (HU-27): el titular corre de derecha a izquierda y,
## al salir, pide el siguiente a News. Solo dibuja.

const HEIGHT: float = HudLayout.NEWS_HEIGHT
const BACKGROUND: Color = Color(0.08, 0.08, 0.1, 0.85)
const TAG_COLOR: Color = Color(0.85, 0.15, 0.15)
const TAG_WIDTH: float = 120.0
const FONT_SIZE: int = 24
const GAP: float = 16.0

var _label: Label
var _speed: float


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	offset_top = -HudLayout.bottom_height()
	offset_bottom = -HudLayout.NAV_HEIGHT
	clip_contents = true
	_speed = Config.get_float("news", "scroll_speed")
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", FONT_SIZE)
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.size.y = HEIGHT
	add_child(_label)
	var tag: Label = Label.new()
	tag.text = tr("NEWS_TAG")
	tag.add_theme_font_size_override("font_size", FONT_SIZE)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tag.size = Vector2(TAG_WIDTH, HEIGHT)
	var tag_back: ColorRect = ColorRect.new()
	tag_back.color = TAG_COLOR
	tag_back.size = tag.size
	tag_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tag_back)
	add_child(tag)
	_next()


func _process(delta: float) -> void:
	visible = Profile.has_name()
	if not visible:
		return
	_label.position.x -= _speed * delta
	if _label.position.x + _label.size.x < TAG_WIDTH:
		_next()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACKGROUND)


func _next() -> void:
	_label.text = News.next_text()
	_label.size.x = _label.get_minimum_size().x
	_label.position = Vector2(maxf(size.x, TAG_WIDTH) + GAP, 0.0)
