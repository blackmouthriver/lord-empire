class_name BusinessPanel
extends PanelContainer
## Pantalla "Negocios" (HU-37): la panadería de la historia y los negocios comprables, con su
## ingreso, botón de comprar o subir de nivel y el precio elegido. Solo envía comandos a Shops;
## se arma en código.

const PANEL_SIZE: Vector2 = Vector2(660.0, 0.0)
const LIST_HEIGHT: float = 700.0
const BACKGROUND: Color = Color(0.1, 0.09, 0.06, 0.97)
const TITLE_SIZE: int = 36
const TEXT_SIZE: int = 24
const SMALL_SIZE: int = 20
const BUTTON_HEIGHT: float = 64.0
const MARGIN: int = 24
const SCROLL_GAP: float = 16.0
const OWNED_COLOR: Color = Color(1.0, 0.9, 0.55)
const LOSS_COLOR: Color = Color(1.0, 0.55, 0.5)
const LOCKED_COLOR: Color = Color(0.65, 0.65, 0.7)
const PRICE_KEYS: Array[String] = ["SHOP_PRICE_LOW", "SHOP_PRICE_NORMAL", "SHOP_PRICE_HIGH"]

var _rows: VBoxContainer
## Negocio con la lista de gerentes abierta (HU-38); vacío si ninguno.
var _expanded: String = ""
## Negocio que se tocó en el mapa (HU-48): solo se muestra ese; vacío muestra todos.
var _only: String = ""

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
	column.add_child(_label(tr("SHOPS_TITLE"), TITLE_SIZE, Color.WHITE))
	column.add_child(_label(tr("SHOPS_HINT"), SMALL_SIZE, LOCKED_COLOR))
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(_width(), LIST_HEIGHT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 18)
	scroll.add_child(_rows)
	column.add_child(_button(tr("CLOSE"), hide))
	EventBus.money_changed.connect(func(_total: BigNumber) -> void: _refresh_if_open())
	EventBus.shop_changed.connect(func(_id: String) -> void: _refresh_if_open())
	EventBus.shop_bought.connect(func(_id: String) -> void: _refresh_if_open())
	EventBus.rival_bought_shop.connect(func(_id: String, _company: int) -> void: _refresh_if_open())
	EventBus.game_hour_changed.connect(func(_hour: float) -> void: _refresh_if_open())
	EventBus.shops_paid.connect(func(_total: float) -> void: _refresh_if_open())


## Muestra la lista de negocios.
func open() -> void:
	_only = ""
	_show()


## Muestra solo el negocio que se tocó en el mapa (HU-48), con sus gerentes a la vista.
func open_shop(shop_id: String) -> void:
	_only = shop_id
	_expanded = shop_id
	_show()


func _show() -> void:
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
	if _only == ShopsLayer.BAKERY_ID:
		var owned: bool = GameState.bakery_state != BakeryRules.State.NONE
		_rows.add_child(_label(_bakery_text(), TEXT_SIZE, OWNED_COLOR if owned else LOCKED_COLOR))
	elif _only.is_empty() and GameState.bakery_state != BakeryRules.State.NONE:
		_rows.add_child(_label(_bakery_text(), TEXT_SIZE, OWNED_COLOR))
	for spec: ShopSpec in Shops.catalog.shops():
		if _only.is_empty() or _only == spec.id:
			_rows.add_child(_shop_row(spec))
	if not _only.is_empty():
		_rows.add_child(_button(tr("SHOPS_SEE_ALL"), open))


func _bakery_text() -> String:
	if GameState.bakery_state == BakeryRules.State.NONE:
		return tr("SHOP_BAKERY_LOCKED")
	if GameState.bakery_state == BakeryRules.State.BURNED:
		return tr("SHOP_BAKERY_BURNED")
	var per_minute: float = Business.rules().income_per_minute * Zones.bakery_factor()
	return tr("SHOP_BAKERY_OPEN") % roundi(per_minute)


func _shop_row(spec: ShopSpec) -> VBoxContainer:
	var row: VBoxContainer = VBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var level: int = Shops.level(spec.id)
	if not Shops.is_unlocked(spec.id):
		var needed: int = Config.get_int_array("career", "stage_levels")[spec.unlock_stage]
		row.add_child(
			_label(tr("SHOP_LOCKED") % [tr(spec.name_key), needed], TEXT_SIZE, LOCKED_COLOR)
		)
		return row
	if level == 0 and RivalShops.owner_of(spec.id) >= 0:
		return _rival_shop_row(row, spec)
	if level == 0:
		var line: String = tr("SHOP_FOR_SALE") % [tr(spec.name_key), roundi(spec.income_per_minute)]
		row.add_child(_label(line + _effect_text(spec), TEXT_SIZE, Color.WHITE))
		var buy: Button = _button(
			tr("SHOP_BUY") % _money(spec.cost), func() -> void: Shops.buy(spec.id)
		)
		buy.disabled = not Shops.can_buy(spec.id)
		row.add_child(buy)
		return row
	row.add_child(_label(_owned_text(spec, level) + _effect_text(spec), TEXT_SIZE, OWNED_COLOR))
	row.add_child(_label(_demand_text(spec.id), SMALL_SIZE, Color.WHITE))
	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	row.add_child(buttons)
	var up: Button = _button(
		tr("SHOP_UPGRADE") % _money(Shops.upgrade_cost(spec.id)),
		func() -> void: Shops.upgrade(spec.id)
	)
	up.disabled = not Shops.can_upgrade(spec.id)
	buttons.add_child(up)
	var price: ShopRules.Price = Shops.price(spec.id)
	var next: ShopRules.Price = ((price + 1) % PRICE_KEYS.size()) as ShopRules.Price
	buttons.add_child(
		_button(tr(PRICE_KEYS[price]), func() -> void: Shops.set_price(spec.id, next))
	)
	_add_manager_rows(row, spec.id)
	return row


## Negocio de un rival (HU-61): de quién es y "Quitárselo" pagando más.
func _rival_shop_row(row: VBoxContainer, spec: ShopSpec) -> VBoxContainer:
	var rival: RivalCompany = Rivals.company(RivalShops.owner_of(spec.id))
	var line: String = tr("SHOP_RIVAL_OWNED") % [tr(spec.name_key), tr(rival.name_key)]
	row.add_child(_label(line, TEXT_SIZE, rival.color.lerp(Color.WHITE, 0.45)))
	var take: Button = _button(
		tr("SHOP_TAKE_OVER") % _money(RivalShops.takeover_cost(spec.id)),
		func() -> void: RivalShops.take_over(spec.id)
	)
	take.disabled = not RivalShops.can_take_over(spec.id)
	row.add_child(take)
	return row


## Gerente del negocio (HU-38): quién es y, con la lista abierta, contratar o despedir.
func _add_manager_rows(row: VBoxContainer, shop_id: String) -> void:
	var manager: ManagerSpec = Shops.catalog.find_manager(ShopStaff.manager_of(shop_id))
	var status: String = tr("SHOP_NO_MANAGER")
	if manager != null:
		status = tr("SHOP_MANAGER") % tr(manager.name_key)
	row.add_child(_label(status, SMALL_SIZE, LOCKED_COLOR))
	row.add_child(_button(tr("SHOP_MANAGERS"), func() -> void: _toggle(shop_id)))
	if _expanded != shop_id:
		return
	_add_books_rows(row, shop_id)
	if manager != null:
		row.add_child(
			_button(tr("SHOP_FIRE_MANAGER"), func() -> void: ShopStaff.fire_manager(shop_id))
		)
		return
	for option: ManagerSpec in Shops.catalog.managers():
		var text: String = (
			tr("SHOP_HIRE_MANAGER")
			% [
				tr(option.name_key),
				roundi(option.skill * 100.0),
				roundi(option.salary_per_hour),
				_money(option.hire_cost)
			]
		)
		var hire: Button = _button(text, func() -> void: ShopStaff.hire_manager(shop_id, option.id))
		hire.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hire.disabled = not ShopStaff.can_hire(shop_id, option.id)
		row.add_child(hire)


## Gestión del negocio (HU-50): cuentas de un día de juego y empleados.
func _add_books_rows(row: VBoxContainer, shop_id: String) -> void:
	var books: ShopLedger = ShopStaff.ledger(shop_id, Housing.day_seconds())
	var text: String = (
		tr("SHOP_BOOKS")
		% [
			roundi(books.income),
			roundi(books.supplies),
			roundi(books.staff),
			roundi(books.manager),
			roundi(books.rent),
			roundi(books.net())
		]
	)
	row.add_child(_label(text, SMALL_SIZE, OWNED_COLOR if books.net() >= 0.0 else LOSS_COLOR))
	row.add_child(_label(tr("SHOP_HISTORY"), SMALL_SIZE, LOCKED_COLOR))
	row.add_child(ProfitChart.new(GameState.shop_history.series(shop_id)))
	var spec: ShopSpec = Shops.catalog.find(shop_id)
	var staff: String = (
		tr("SHOP_EMPLOYEES")
		% [
			ShopStaff.employees(shop_id),
			Shops.rules().max_employees,
			roundi(Shops.rules().employee_bonus * 100.0),
			roundi(spec.employee_salary)
		]
	)
	row.add_child(_label(staff, SMALL_SIZE, Color.WHITE))
	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	row.add_child(buttons)
	var hire: Button = _button(
		tr("SHOP_HIRE_EMPLOYEE"), func() -> void: ShopStaff.hire_employee(shop_id)
	)
	hire.disabled = not ShopStaff.can_hire_employee(shop_id)
	buttons.add_child(hire)
	var fire: Button = _button(
		tr("SHOP_FIRE_EMPLOYEE"), func() -> void: ShopStaff.fire_employee(shop_id)
	)
	fire.disabled = ShopStaff.employees(shop_id) == 0
	buttons.add_child(fire)


func _toggle(shop_id: String) -> void:
	_expanded = "" if _expanded == shop_id else shop_id
	_refresh()


func _owned_text(spec: ShopSpec, level: int) -> String:
	var text: String = (
		tr("SHOP_OWNED") % [tr(spec.name_key), level, roundi(Shops.income_per_minute(spec.id))]
	)
	# Cerrado por una denuncia de Salgado (HU-42).
	if Tricks.is_closed(spec.id):
		text += "\n" + tr("SHOP_CLOSED_LAWSUIT") % GameState.closed_shops[spec.id]
	var milestone: int = Shops.rules().next_milestone(level)
	if milestone > 0:
		text += "\n" + tr("SHOP_NEXT_MILESTONE") % milestone
	return text


## Demanda de ahora (HU-80): el total y de dónde sale (barrio, competencia, hora y noticias).
func _demand_text(shop_id: String) -> String:
	var parts: Dictionary = Shops.demand_parts(shop_id)
	return (
		tr("SHOP_DEMAND")
		% [
			roundi(Shops.demand(shop_id) * 100.0),
			roundi(parts["turf"] * 100.0),
			roundi(parts["competition"] * 100.0),
			parts["competitors"],
			roundi(parts["hour"] * 100.0),
			roundi(parts["news"] * 100.0),
		]
	)


## Efecto en la empresa de los negocios de ciudad (HU-39); vacío si no tiene.
func _effect_text(spec: ShopSpec) -> String:
	var text: String = ""
	for effect_name: String in spec.effects:
		var line: String = tr("SHOP_EFFECT_" + effect_name.to_upper())
		if line.contains("%d"):
			line = line % roundi(spec.effects[effect_name] * 100.0)
		text += "\n" + line
	return text


func _money(amount: float) -> String:
	return tr("MONEY_SHORT") % BigNumber.from_float(amount).to_short_string()


func _width() -> float:
	return PANEL_SIZE.x - 2.0 * MARGIN


func _label(text: String, font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = _width() - SCROLL_GAP
	return label


func _button(text: String, action: Callable) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0.0, BUTTON_HEIGHT)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", TEXT_SIZE)
	button.pressed.connect(action)
	return button
