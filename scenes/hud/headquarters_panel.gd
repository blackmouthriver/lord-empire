class_name HeadquartersPanel
extends PanelContainer
## Panel de la sede de la empresa (HU-49): nivel de la sede, cupos, resumen de ganancias y
## salarios, subir de nivel y accesos a la flotilla y a las mejoras de la empresa (con la
## central de despacho). Con la ciudad ganada, vender o delegar (HU-62). Solo muestra y manda
## comandos; se arma en código.

signal fleet_requested
signal company_requested
signal maintenance_requested
## Se tocó "Bolsa" (HU-57).
signal stocks_requested
## Se pidieron los bonos de Influencia (HU-63).
signal bonuses_requested

const PANEL_SIZE: Vector2 = Vector2(640.0, 0.0)
const BACKGROUND: Color = Color(0.08, 0.1, 0.16, 0.97)
const TITLE_SIZE: int = 36
const TEXT_SIZE: int = 24
const HINT_SIZE: int = 20
const BUTTON_HEIGHT: float = 72.0
const MARGIN: int = 24
const SECONDS_PER_MINUTE: float = 60.0
const TEXT_COLOR: Color = Color(0.9, 0.9, 0.95)
const GOOD_COLOR: Color = Color(0.5, 1.0, 0.55)
const COST_COLOR: Color = Color(1.0, 0.65, 0.55)
const NEXT_COLOR: Color = Color(1.0, 0.85, 0.4)

var _title: Label
var _cars: Label
var _income: Label
var _costs: Label
var _next: Label
var _upgrade: Button
var _prestige: PrestigeBox


func _ready() -> void:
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
	_title = _label(TITLE_SIZE, Color.WHITE)
	_cars = _label(TEXT_SIZE, TEXT_COLOR)
	_income = _label(TEXT_SIZE, GOOD_COLOR)
	_costs = _label(TEXT_SIZE, COST_COLOR)
	_next = _label(HINT_SIZE, NEXT_COLOR)
	for label: Label in [_title, _cars, _income, _costs, _next]:
		column.add_child(label)
	_upgrade = _button("", func() -> void: Headquarters.upgrade())
	column.add_child(_upgrade)
	var shortcuts: HBoxContainer = HBoxContainer.new()
	shortcuts.add_theme_constant_override("separation", 12)
	column.add_child(shortcuts)
	shortcuts.add_child(_button(tr("FLEET"), func() -> void: fleet_requested.emit()))
	shortcuts.add_child(_button(tr("COMPANY_BUTTON"), func() -> void: company_requested.emit()))
	column.add_child(_button(tr("MAINTENANCE_TITLE"), func() -> void: maintenance_requested.emit()))
	# Bolsa (HU-57): con candado hasta dominar [stocks.cities_needed] ciudades.
	column.add_child(_button(tr("STOCKS_BUTTON"), func() -> void: stocks_requested.emit()))
	# Prestigio (HU-62): vender o delegar la ciudad ganada.
	_prestige = PrestigeBox.new()
	column.add_child(_prestige)
	_prestige.bonuses_requested.connect(func() -> void: bonuses_requested.emit())
	column.add_child(_button(tr("CLOSE"), hide))
	EventBus.hq_upgraded.connect(func(_level: int) -> void: _refresh_if_open())
	EventBus.money_changed.connect(func(_total: BigNumber) -> void: _refresh_if_open())


## Muestra la sede.
func open() -> void:
	_refresh()
	show()
	reset_size()
	set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)


func _refresh_if_open() -> void:
	if visible:
		_refresh()


func _refresh() -> void:
	_prestige.refresh()
	var rules: HeadquartersRules = Headquarters.rules()
	var level: int = GameState.hq_level
	_title.text = tr("HQ_TITLE") % tr(rules.name_key(level))
	_cars.text = (tr("HQ_CARS") % [GameState.fleet_cars, Fleet.max_cars(), Fleet.driver_count()])
	_income.text = tr("HQ_INCOME") % [roundi(_shops_per_minute()), roundi(_zones_per_minute())]
	_costs.text = tr("HQ_SALARIES") % roundi(Fleet.salary_per_hour() * Fleet.driver_count())
	var check: HeadquartersRules.Check = Headquarters.check_upgrade()
	_next.visible = check != HeadquartersRules.Check.MAXED
	_upgrade.disabled = check != HeadquartersRules.Check.OK
	if check == HeadquartersRules.Check.MAXED:
		_upgrade.text = tr("HQ_MAXED")
		return
	_next.text = (
		tr("HQ_NEXT")
		% [
			tr(rules.name_key(level + 1)),
			rules.next_min_level(level),
			rules.next_min_drivers(level),
			rules.max_cars(level + 1),
		]
	)
	var cost: String = BigNumber.from_float(rules.next_cost(level)).to_short_string()
	_upgrade.text = tr("HQ_UPGRADE") % [tr(rules.name_key(level + 1)), cost]
	# La alcaldía congeló la sede (HU-44).
	if Headquarters.is_frozen():
		_upgrade.text = tr("HQ_FROZEN")
		_upgrade.disabled = true


func _shops_per_minute() -> float:
	var total: float = 0.0
	for spec: ShopSpec in Shops.catalog.shops():
		total += ShopStaff.ledger(spec.id, SECONDS_PER_MINUTE).net()
	return total


func _zones_per_minute() -> float:
	return Zones.board().player_count() * Config.get_float("zones", "income_per_minute")


func _label(font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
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
