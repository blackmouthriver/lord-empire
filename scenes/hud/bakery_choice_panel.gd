class_name BakeryChoicePanel
extends PanelContainer
## Después del incendio de la panadería (HU-32): elegir seguro o préstamo. No se puede cerrar
## sin elegir. Solo envía el comando a Business; se arma en código.

const PANEL_SIZE: Vector2 = Vector2(620.0, 0.0)
const BACKGROUND: Color = Color(0.16, 0.08, 0.06, 0.97)
const TITLE_SIZE: int = 36
const BUTTON_SIZE: int = 26
const BUTTON_HEIGHT: float = 140.0
const MARGIN: int = 24

var _insurance: Button
var _loan: Button


func _ready() -> void:
	hide()
	custom_minimum_size = PANEL_SIZE
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = BACKGROUND
	style.set_corner_radius_all(18)
	style.set_content_margin_all(MARGIN)
	add_theme_stylebox_override("panel", style)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	add_child(column)
	var title: Label = Label.new()
	title.text = tr("BAKERY_CHOICE_TITLE")
	title.add_theme_font_size_override("font_size", TITLE_SIZE)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.custom_minimum_size.x = _content_width()
	column.add_child(title)
	_insurance = _button(BakeryRules.Choice.INSURANCE)
	column.add_child(_insurance)
	_loan = _button(BakeryRules.Choice.LOAN)
	column.add_child(_loan)
	EventBus.money_changed.connect(func(_total: BigNumber) -> void: _refresh())


## Muestra la elección si la panadería espera reconstruirse.
func open() -> void:
	if not Business.is_waiting_choice():
		return
	_refresh()
	show()
	reset_size()
	set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)


func _refresh() -> void:
	var rules: BakeryRules = Business.rules()
	if rules == null:
		return
	_insurance.text = tr("BAKERY_INSURANCE") % _money(rules.insurance_cost)
	_insurance.disabled = not Business.can_use_insurance()
	_loan.text = tr("BAKERY_LOAN") % _money(rules.loan_repay)


func _money(amount: float) -> String:
	return tr("MONEY_SHORT") % BigNumber.from_float(amount).to_short_string()


func _content_width() -> float:
	return PANEL_SIZE.x - 2.0 * MARGIN


func _button(choice: BakeryRules.Choice) -> Button:
	var button: Button = Button.new()
	button.custom_minimum_size = Vector2(_content_width(), BUTTON_HEIGHT)
	button.add_theme_font_size_override("font_size", BUTTON_SIZE)
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.pressed.connect(
		func() -> void:
			if Business.choose(choice):
				hide()
	)
	return button
