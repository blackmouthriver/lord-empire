class_name GoldPanel
extends PanelContainer
## Pantalla de los lingotes (HU-64): reparar y llenar el tanque al instante, horas offline
## extra y pinturas del taxi. Solo muestra y manda comandos a GoldShop; se arma en código.

const PANEL_SIZE: Vector2 = Vector2(660.0, 0.0)
const BACKGROUND: Color = Color(0.13, 0.11, 0.06, 0.97)
const TITLE_SIZE: int = 36
const TEXT_SIZE: int = 24
const BUTTON_HEIGHT: float = 68.0
const SWATCH_SIZE: Vector2 = Vector2(40.0, 40.0)
const MARGIN: int = 24
const GOLD_COLOR: Color = Color(1.0, 0.85, 0.35)

var _rows: VBoxContainer
var _balance: Label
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
	column.add_child(_label(tr("GOLD_TITLE"), TITLE_SIZE, Color.WHITE))
	_balance = _label("", TEXT_SIZE, GOLD_COLOR)
	column.add_child(_balance)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 10)
	column.add_child(_rows)
	column.add_child(_button(tr("CLOSE"), hide))
	EventBus.gold_changed.connect(func(_total: int) -> void: _refresh_if_open())
	EventBus.fuel_changed.connect(func(_liters: float) -> void: _refresh_if_open())


## Abre la pantalla con los precios y lingotes actuales.
func open() -> void:
	_refresh()
	show()
	reset_size()
	set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)


func _refresh_if_open() -> void:
	if visible:
		_gate.request()


func _refresh() -> void:
	_balance.text = tr("GOLD_LABEL") % GameState.gold_bars
	for child: Node in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	var rules: GoldRules = GoldShop.rules()
	_add(tr("GOLD_REPAIR") % rules.repair_cost, GoldShop.can_repair(), GoldShop.instant_repair)
	_add(tr("GOLD_REFUEL") % rules.refuel_cost, GoldShop.can_refuel(), GoldShop.instant_refuel)
	var hour_cost: int = GoldShop.offline_hour_cost()
	var hour_text: String = tr("GOLD_OFFLINE_MAX")
	if hour_cost >= 0:
		hour_text = tr("GOLD_OFFLINE") % [GoldShop.extra_offline_hours(), hour_cost]
	_add(hour_text, hour_cost >= 0 and GameState.gold_bars >= hour_cost, GoldShop.buy_offline_hour)
	_rows.add_child(_label(tr("GOLD_PAINTS"), TEXT_SIZE, Color.WHITE))
	for id: String in rules.paint_ids():
		_rows.add_child(_paint_row(rules, id))


func _paint_row(rules: GoldRules, id: String) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var swatch: ColorRect = ColorRect.new()
	swatch.color = rules.paint_color(id)
	swatch.custom_minimum_size = SWATCH_SIZE
	swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(swatch)
	var owned: bool = GameState.owned_paints.has(id)
	var text: String = tr(rules.paint_name_key(id))
	if GameState.taxi_paint == id:
		text = tr("GOLD_PAINT_IN_USE") % text
	elif owned:
		text = tr("GOLD_PAINT_USE") % text
	else:
		text = tr("GOLD_PAINT_BUY") % [text, rules.paint_cost(id)]
	var enabled: bool = (
		GameState.taxi_paint != id and (owned or GameState.gold_bars >= rules.paint_cost(id))
	)
	var button: Button = _button(text, func() -> void: GoldShop.buy_paint(id))
	button.disabled = not enabled
	row.add_child(button)
	return row


func _add(text: String, enabled: bool, action: Callable) -> void:
	var button: Button = _button(text, func() -> void: action.call())
	button.disabled = not enabled
	_rows.add_child(button)


func _label(text: String, font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Un texto con salto de línea sin ancho mínimo se estira hacia abajo sin fin.
	label.custom_minimum_size.x = PANEL_SIZE.x - 2 * MARGIN
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _button(text: String, action: Callable) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0.0, BUTTON_HEIGHT)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.clip_text = true
	button.add_theme_font_size_override("font_size", TEXT_SIZE)
	button.pressed.connect(action)
	return button
