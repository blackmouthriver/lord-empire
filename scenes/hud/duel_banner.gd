class_name DuelBanner
extends PanelContainer
## Aviso del duelo (HU-30) arriba del noticiero: cuántos segundos faltan para que llegue el
## taxi de Salgado o, si ya se recogió al VIP, que hay que llevarlo a tiempo. Solo dibuja.

const HEIGHT: float = 52.0
## Espacio que deja abajo para el noticiero.
const BOTTOM_GAP: float = 60.0
const FONT_SIZE: int = 26
const BACKGROUND: Color = Color(0.42, 0.18, 0.55, 0.92)

var _label: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = BACKGROUND
	add_theme_stylebox_override("panel", style)
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", FONT_SIZE)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_label)
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	offset_top = -BOTTOM_GAP - HEIGHT
	offset_bottom = -BOTTOM_GAP
	hide()


func _process(_delta: float) -> void:
	visible = Duels.is_running()
	if not visible:
		return
	if Duels.has_vip():
		_label.text = tr("DUEL_DELIVER")
	else:
		_label.text = tr("DUEL_COUNTDOWN") % ceili(Duels.remaining())
