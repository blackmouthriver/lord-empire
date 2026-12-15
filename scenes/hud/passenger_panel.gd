class_name PassengerPanel
extends PanelContainer
## Diálogo de un pasajero recurrente al terminar su viaje especial (HU-28): quién es, qué viaje
## de su historia fue, lo que dijo y el premio. Solo dibuja; se arma en código.

const PANEL_SIZE: Vector2 = Vector2(620.0, 0.0)
const BACKGROUND: Color = Color(0.13, 0.11, 0.06, 0.97)
const NAME_COLOR: Color = Color(1.0, 0.82, 0.1)
const TITLE_SIZE: int = 38
const TEXT_SIZE: int = 28
const BUTTON_HEIGHT: float = 80.0
const MARGIN: int = 24

var _name: Label
var _step: Label
var _text: Label
var _reward: Label


func _ready() -> void:
	hide()
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	custom_minimum_size = PANEL_SIZE
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = BACKGROUND
	style.set_corner_radius_all(18)
	style.set_content_margin_all(MARGIN)
	add_theme_stylebox_override("panel", style)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	add_child(column)
	_name = _label(column, TITLE_SIZE)
	_name.add_theme_color_override("font_color", NAME_COLOR)
	_step = _label(column, TEXT_SIZE - 4)
	_text = _label(column, TEXT_SIZE)
	_reward = _label(column, TEXT_SIZE)
	var close: Button = Button.new()
	close.text = tr("CLOSE")
	close.custom_minimum_size = Vector2(0.0, BUTTON_HEIGHT)
	close.add_theme_font_size_override("font_size", TEXT_SIZE)
	close.pressed.connect(hide)
	column.add_child(close)
	EventBus.passenger_trip_done.connect(open)


## Muestra el diálogo del viaje step (desde 0) del pasajero id.
func open(id: String, step: int, reward: Reward) -> void:
	var story: PassengerStory = Passengers.book().find(id)
	if story == null or step < 0 or step >= story.step_count():
		return
	_name.text = "★ " + tr(story.name_key)
	_step.text = tr("PASSENGER_STEP") % [step + 1, story.step_count()]
	_text.text = tr("PASSENGER_QUOTE") % tr(story.step_texts[step])
	var prize: String = tr("MONEY_SHORT") % BigNumber.from_float(reward.money).to_short_string()
	if reward.gold > 0:
		prize += " + " + tr("GOLD_SHORT") % reward.gold
	_reward.text = tr("PASSENGER_REWARD") % prize
	show()
	reset_size()
	set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)


func _label(parent: Control, font_size: int) -> Label:
	var label: Label = Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = PANEL_SIZE.x - 2.0 * MARGIN
	parent.add_child(label)
	return label
