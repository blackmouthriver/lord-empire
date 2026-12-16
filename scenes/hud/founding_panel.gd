class_name FoundingPanel
extends PanelContainer
## Fundación de la empresa (HU-79): al comprar el primer taxi propio el jugador escribe el
## nombre y elige el logo. Al fundarla sale una viñeta con el logo, el nombre y la fecha. Solo
## muestra y manda el comando Founding.found(); se arma en código.

const PANEL_WIDTH: float = 640.0
const MARGIN: int = 26
## Ancho de los textos: el del panel menos sus márgenes.
const TEXT_WIDTH: float = PANEL_WIDTH - 2.0 * MARGIN
const TITLE_SIZE: int = 36
const TEXT_SIZE: int = 24
const LOGO_BUTTON: Vector2 = Vector2(84.0, 84.0)
const BIG_LOGO: Vector2 = Vector2(220.0, 220.0)
const INPUT_HEIGHT: float = 70.0
const SELECTED_COLOR: Color = Color(1.0, 0.8, 0.1)
const HINT_COLOR: Color = Color(0.7, 0.72, 0.8)
const GOLD: Color = Color(1.0, 0.82, 0.35)

var _logo: int = 0
var _column: VBoxContainer
var _name_input: LineEdit
var _found_button: Button
var _logo_buttons: Array[Button] = []


func _ready() -> void:
	hide()
	custom_minimum_size = Vector2(PANEL_WIDTH, 0.0)
	add_theme_stylebox_override("panel", UiKit.panel_style(MARGIN))
	_column = VBoxContainer.new()
	_column.add_theme_constant_override("separation", 16)
	add_child(_column)
	EventBus.founding_ready.connect(open)
	# Partidas de antes de HU-79 con taxi propio: se funda al abrir el juego.
	_open_if_due.call_deferred()


## Abre el formulario con el nombre propuesto.
func open() -> void:
	if Founding.is_founded():
		return
	_build_form()
	show()
	_center.call_deferred()


func _open_if_due() -> void:
	if Founding.is_due():
		open()


func _build_form() -> void:
	_clear()
	_column.add_child(UiKit.centered(tr("FOUNDING_TITLE"), TITLE_SIZE, Color.WHITE, TEXT_WIDTH))
	_column.add_child(UiKit.centered(tr("FOUNDING_TEXT"), TEXT_SIZE, HINT_COLOR, TEXT_WIDTH))
	_name_input = LineEdit.new()
	_name_input.text = Founding.suggested_name()
	_name_input.max_length = Founding.max_length()
	_name_input.custom_minimum_size = Vector2(0.0, INPUT_HEIGHT)
	_name_input.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_input.add_theme_font_size_override("font_size", TITLE_SIZE - 6)
	_name_input.text_changed.connect(func(_text: String) -> void: _update_button())
	_column.add_child(_name_input)
	_column.add_child(UiKit.centered(tr("FOUNDING_LOGO"), TEXT_SIZE, Color.WHITE, TEXT_WIDTH))
	_column.add_child(_logo_row())
	_found_button = UiKit.button(tr("FOUNDING_CONFIRM"), _confirm)
	_column.add_child(_found_button)
	_update_button()


func _logo_row() -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_logo_buttons.clear()
	for index: int in Founding.logo_count():
		var button: Button = Button.new()
		button.custom_minimum_size = LOGO_BUTTON
		var view: CompanyLogo = CompanyLogo.new()
		view.logo = index
		view.set_anchors_preset(Control.PRESET_FULL_RECT)
		view.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(view)
		button.pressed.connect(_pick_logo.bind(index))
		row.add_child(button)
		_logo_buttons.append(button)
	_pick_logo(0)
	return row


func _pick_logo(index: int) -> void:
	_logo = index
	for at: int in _logo_buttons.size():
		var style: StyleBoxFlat = UiKit.panel_style(4)
		if at == index:
			style.set_border_width_all(4)
			style.border_color = SELECTED_COLOR
		_logo_buttons[at].add_theme_stylebox_override("normal", style)


func _update_button() -> void:
	_found_button.disabled = not Founding.is_valid_name(_name_input.text)


func _confirm() -> void:
	if Founding.found(_name_input.text, _logo):
		_show_vignette()


## Viñeta de la fundación: logo grande, nombre y fecha.
func _show_vignette() -> void:
	_clear()
	var view: CompanyLogo = CompanyLogo.new()
	view.logo = Founding.logo()
	view.custom_minimum_size = BIG_LOGO
	view.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_column.add_child(view)
	var title: String = tr("FOUNDING_BORN") % Founding.company_name()
	_column.add_child(UiKit.centered(title, TITLE_SIZE, GOLD, TEXT_WIDTH))
	_column.add_child(
		UiKit.centered(
			tr("FOUNDING_DATE") % Founding.founded_text(), TEXT_SIZE, Color.WHITE, TEXT_WIDTH
		)
	)
	_column.add_child(UiKit.centered(tr("FOUNDING_STORY"), TEXT_SIZE, HINT_COLOR, TEXT_WIDTH))
	_column.add_child(UiKit.button(tr("NAME_CONTINUE"), hide))
	_center.call_deferred()


func _clear() -> void:
	for child: Node in _column.get_children():
		_column.remove_child(child)
		child.queue_free()


func _center() -> void:
	size = Vector2.ZERO
	set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
