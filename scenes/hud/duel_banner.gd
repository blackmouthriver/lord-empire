class_name DuelBanner
extends PanelContainer
## Aviso del duelo arriba del noticiero: en la carrera (HU-30), cuántos segundos faltan para
## que llegue el taxi de Salgado o que hay que llevar al VIP a tiempo; en la guerra de precios
## (HU-33), el marcador y el tiempo que queda. Solo dibuja.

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
	var war: PriceWar = PriceWars.war()
	visible = Duels.is_running() or war != null
	if not visible:
		return
	if war != null:
		var left: int = ceili(war.remaining())
		var clock: String = "%d:%02d" % [floori(left / 60.0), left % 60]
		_label.text = tr("PRICE_WAR_BANNER") % [war.player_trips, war.rival_trips, clock]
	elif Duels.has_vip():
		_label.text = tr("DUEL_DELIVER")
	else:
		_label.text = tr("DUEL_COUNTDOWN") % ceili(Duels.remaining())
