class_name MaintenancePanel
extends PanelContainer
## Taller de la flotilla (HU-53): estado de las piezas del taxi de cada conductor, reparar los
## dañados y cambiar piezas. Se abre desde la sede. Solo muestra y manda comandos a
## Maintenance; se arma en código.

const PANEL_SIZE: Vector2 = Vector2(660.0, 0.0)
const LIST_HEIGHT: float = 620.0
const BACKGROUND: Color = Color(0.08, 0.1, 0.16, 0.97)
const TITLE_SIZE: int = 36
const TEXT_SIZE: int = 22
const BUTTON_HEIGHT: float = 64.0
const MARGIN: int = 24
const OK_COLOR: Color = Color(0.85, 0.9, 1.0)
const BROKEN_COLOR: Color = Color(1.0, 0.5, 0.45)
const HINT_COLOR: Color = Color(0.7, 0.74, 0.82)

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
	column.add_child(_label(tr("MAINTENANCE_TITLE"), TITLE_SIZE, Color.WHITE))
	column.add_child(_label(tr("MAINTENANCE_HINT"), TEXT_SIZE, HINT_COLOR))
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(_width(), LIST_HEIGHT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 16)
	scroll.add_child(_rows)
	column.add_child(_button(tr("CLOSE"), hide))
	EventBus.fleet_taxi_changed.connect(func(_index: int) -> void: _refresh_if_open())
	EventBus.fleet_taxi_broke.connect(func(_index: int) -> void: _refresh_if_open())
	EventBus.money_changed.connect(func(_total: BigNumber) -> void: _refresh_if_open())


## Muestra el estado de todos los taxis con conductor.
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
	if Fleet.driver_count() == 0:
		_rows.add_child(_label(tr("MAINTENANCE_EMPTY"), TEXT_SIZE, HINT_COLOR))
	for index: int in Fleet.driver_count():
		_rows.add_child(_taxi_row(index))


func _taxi_row(index: int) -> VBoxContainer:
	var row: VBoxContainer = VBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var rules: CarMaintenance = Maintenance.rules()
	var wears: Dictionary[String, float] = Maintenance.wears(index)
	var parts: PackedStringArray = []
	for part_id: String in rules.part_ids():
		var left: int = roundi((1.0 - wears.get(part_id, 0.0)) * 100.0)
		parts.append(tr("MAINTENANCE_PART") % [tr(rules.name_key(part_id)), left])
	var broken: bool = Maintenance.is_broken(index)
	var title: String = tr("MAINTENANCE_TAXI") % driver_name(index)
	if broken:
		title += " · " + tr("MAINTENANCE_BROKEN")
	row.add_child(_label(title, TEXT_SIZE, BROKEN_COLOR if broken else Color.WHITE))
	row.add_child(_label(" · ".join(parts), TEXT_SIZE, OK_COLOR))
	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 8)
	row.add_child(buttons)
	if broken:
		var cost: String = _money(Maintenance.price_of(rules.repair_cost))
		buttons.add_child(
			_button(tr("MAINTENANCE_REPAIR") % cost, func() -> void: Maintenance.repair(index))
		)
	for part_id: String in rules.part_ids():
		var text: String = (
			tr("MAINTENANCE_REPLACE")
			% [tr(rules.name_key(part_id)), _money(Maintenance.price_of(rules.part_cost(part_id)))]
		)
		var replace: Button = _button(
			text, func() -> void: Maintenance.replace_part(index, part_id)
		)
		replace.disabled = wears.get(part_id, 0.0) <= 0.0
		buttons.add_child(replace)
	return row


## Nombre del conductor index, o "Conductor N" si no tiene (también lo usa main).
static func driver_name(index: int) -> String:
	if index < 0 or index >= GameState.drivers.size():
		return ""
	var profile: DriverProfile = GameState.drivers[index].profile
	if not profile.name.is_empty():
		return profile.name
	return TranslationServer.translate("FLEET_DRIVER_N") % (index + 1)


func _money(amount: float) -> String:
	return tr("MONEY_SHORT") % BigNumber.from_float(amount).to_short_string()


func _width() -> float:
	return PANEL_SIZE.x - 2.0 * MARGIN


func _label(text: String, font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = _width()
	return label


func _button(text: String, action: Callable) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0.0, BUTTON_HEIGHT)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", TEXT_SIZE)
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.pressed.connect(action)
	return button
