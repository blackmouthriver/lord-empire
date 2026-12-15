class_name FamilyPanel
extends PanelContainer
## Pantalla de la familia (HU-41): doña Rosa, Valeria y el primo Toño, con lo que dicen y el
## bono que dan. Solo muestra y manda el comando de visitar a Family; se arma en código.

const PANEL_SIZE: Vector2 = Vector2(660.0, 0.0)
const BACKGROUND: Color = Color(0.12, 0.09, 0.14, 0.97)
const TITLE_SIZE: int = 36
const NAME_SIZE: int = 30
const TEXT_SIZE: int = 24
const BUTTON_HEIGHT: float = 64.0
const MARGIN: int = 24
const TEXT_COLOR: Color = Color(0.9, 0.9, 0.95)
const BONUS_COLOR: Color = Color(0.5, 1.0, 0.55)
const OFF_COLOR: Color = Color(0.65, 0.65, 0.7)
const PERCENT: float = 100.0
const SECONDS_PER_MINUTE: float = 60.0

var _rows: VBoxContainer

## Vuelve a armar el panel sin perder un toque (ver RefreshGate).
var _gate: RefreshGate


func _ready() -> void:
	_gate = RefreshGate.attach(self, _refresh)
	hide()
	custom_minimum_size = PANEL_SIZE
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = BACKGROUND
	style.set_corner_radius_all(18)
	style.set_content_margin_all(MARGIN)
	add_theme_stylebox_override("panel", style)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	add_child(column)
	column.add_child(_label(tr("FAMILY_TITLE"), TITLE_SIZE, Color.WHITE))
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 18)
	column.add_child(_rows)
	column.add_child(_button(tr("CLOSE"), hide))
	EventBus.rosa_visited.connect(_refresh_if_open)


## Abre la pantalla con el estado actual de la familia.
func open() -> void:
	_refresh()
	show()
	reset_size()
	set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)


func _refresh_if_open() -> void:
	if visible:
		_gate.request()


func _refresh() -> void:
	for child: Node in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	_rows.add_child(_rosa_row())
	var valeria: float = Family.salary_discount() * PERCENT
	_rows.add_child(
		_member("FAMILY_VALERIA", "FAMILY_VALERIA_LINE", tr("FAMILY_VALERIA_BONUS") % valeria, true)
	)
	var tono: float = Family.repair_discount() * PERCENT
	var tono_text: String = tr("FAMILY_TONO_BONUS") % tono if tono > 0.0 else tr("FAMILY_TONO_DONE")
	_rows.add_child(_member("FAMILY_TONO", "FAMILY_TONO_LINE", tono_text, tono > 0.0))


func _rosa_row() -> VBoxContainer:
	var bonus: float = Config.get_float("family", "rosa_xp_bonus") * PERCENT
	var left: float = Family.rosa_bonus_left()
	var status: String = tr("FAMILY_ROSA_BONUS") % bonus
	if left > 0.0:
		status = tr("FAMILY_ROSA_ACTIVE") % [bonus, ceili(left / SECONDS_PER_MINUTE)]
	var row: VBoxContainer = _member("FAMILY_ROSA", "FAMILY_ROSA_LINE", status, left > 0.0)
	var can_visit: bool = Family.can_visit_rosa()
	var key: String = "FAMILY_ROSA_VISIT" if can_visit else "FAMILY_ROSA_VISITED"
	var visit: Button = _button(tr(key), func() -> void: Family.visit_rosa())
	visit.disabled = not can_visit
	row.add_child(visit)
	return row


func _member(name_key: String, line_key: String, status: String, active: bool) -> VBoxContainer:
	var row: VBoxContainer = VBoxContainer.new()
	row.add_child(_label(tr(name_key), NAME_SIZE, Color.WHITE))
	row.add_child(_label(tr(line_key), TEXT_SIZE, TEXT_COLOR))
	row.add_child(_label(status, TEXT_SIZE, BONUS_COLOR if active else OFF_COLOR))
	return row


func _label(text: String, font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = PANEL_SIZE.x - 2.0 * MARGIN
	return label


func _button(text: String, action: Callable) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0.0, BUTTON_HEIGHT)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", TEXT_SIZE)
	button.pressed.connect(action)
	return button
