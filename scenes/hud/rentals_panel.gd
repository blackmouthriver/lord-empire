class_name RentalsPanel
extends PanelContainer
## Panel de las propiedades para arrendar (HU-40): comprar, administrador, servicios,
## decisiones de inquilinos y vender. Solo muestra y manda comandos a Rentals; se arma en
## código.

const PANEL_SIZE: Vector2 = Vector2(660.0, 0.0)
const BACKGROUND: Color = Color(0.08, 0.1, 0.16, 0.97)
const TITLE_SIZE: int = 36
const TEXT_SIZE: int = 24
const BUTTON_HEIGHT: float = 64.0
const MARGIN: int = 24
const TEXT_COLOR: Color = Color(0.9, 0.9, 0.95)
const OWNED_COLOR: Color = Color(0.5, 1.0, 0.55)
const EVENT_COLOR: Color = Color(1.0, 0.75, 0.4)
## Botones de cada evento de inquilino: la opción prudente y la arriesgada.
const EVENT_CHOICES: Dictionary[RentalProperty.Event, Array] = {
	RentalProperty.Event.NO_PAY: [RentalProperty.Choice.WAIT, RentalProperty.Choice.EVICT],
	RentalProperty.Event.DAMAGE: [RentalProperty.Choice.REPAIR, RentalProperty.Choice.IGNORE],
	RentalProperty.Event.RENEW: [RentalProperty.Choice.ACCEPT, RentalProperty.Choice.RAISE],
}

var _rows: VBoxContainer
## Si no está vacío, solo se muestra esa propiedad (se tocó en el mapa).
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
	column.add_child(_label(tr("RENTALS_TITLE"), TITLE_SIZE, Color.WHITE))
	column.add_child(_label(tr("RENTALS_HINT"), TEXT_SIZE, TEXT_COLOR))
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 12)
	column.add_child(_rows)
	column.add_child(_button(tr("CLOSE"), hide))
	EventBus.rental_changed.connect(func(_id: String) -> void: _refresh_if_open())
	EventBus.rental_event.connect(func(_id: String, _event: int) -> void: _refresh_if_open())
	EventBus.money_changed.connect(func(_total: BigNumber) -> void: _refresh_if_open())


## Abre el panel con todas las propiedades, o solo con only si se tocó una en el mapa.
func open(only: String = "") -> void:
	_only = only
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
	for info: RentalSpec in Rentals.specs():
		if _only.is_empty() or _only == info.id:
			_rows.add_child(_row(info))


func _row(info: RentalSpec) -> VBoxContainer:
	var row: VBoxContainer = VBoxContainer.new()
	var property: RentalProperty = Rentals.owned(info.id)
	var name_text: String = tr(info.name_key)
	if property == null:
		var text: String = (
			tr("RENTAL_FOR_SALE") % [name_text, _money(info.rent_per_day), _money(info.cost)]
		)
		row.add_child(_label(text, TEXT_SIZE, TEXT_COLOR))
		var buy: Button = _button(
			tr("RENTAL_BUY") % _money(info.cost), func() -> void: Rentals.buy(info.id)
		)
		buy.disabled = not Rentals.can_buy(info.id)
		row.add_child(buy)
		return row
	row.add_child(_label(_owned_text(info, property), TEXT_SIZE, OWNED_COLOR))
	if property.event != RentalProperty.Event.NONE:
		_add_event(row, info.id, property)
	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	row.add_child(buttons)
	var admin_key: String = "RENTAL_FIRE_ADMIN" if property.admin else "RENTAL_HIRE_ADMIN"
	var admin_on: bool = not property.admin
	buttons.add_child(_button(tr(admin_key), func() -> void: Rentals.set_admin(info.id, admin_on)))
	if property.unpaid_services > 0.0:
		buttons.add_child(
			_button(
				tr("RENTAL_PAY") % _money(property.unpaid_services),
				func() -> void: Rentals.pay_services(info.id)
			)
		)
	buttons.add_child(
		_button(
			tr("RENTAL_SELL") % _money(Rentals.sale_price(info.id)),
			func() -> void: Rentals.sell(info.id)
		)
	)
	return row


func _owned_text(info: RentalSpec, property: RentalProperty) -> String:
	var text: String = (
		tr("RENTAL_OWNED")
		% [
			tr(info.name_key),
			_money(info.rent_per_day * property.rent_factor),
			_money(property.value)
		]
	)
	if property.vacant_days > 0:
		text += " · " + tr("RENTAL_VACANT")
	if property.admin:
		text += " · " + tr("RENTAL_ADMIN_ON")
	elif property.unpaid_services > 0.0:
		text += " · " + tr("RENTAL_SERVICES_DUE") % _money(property.unpaid_services)
	return text


func _add_event(row: VBoxContainer, id: String, property: RentalProperty) -> void:
	var event_name: String = RentalProperty.Event.keys()[property.event]
	row.add_child(_label(tr("RENTAL_EVENT_" + event_name), TEXT_SIZE, EVENT_COLOR))
	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	row.add_child(buttons)
	for choice: RentalProperty.Choice in EVENT_CHOICES[property.event]:
		var text: String = tr("RENTAL_CHOICE_" + RentalProperty.Choice.keys()[choice])
		if choice == RentalProperty.Choice.REPAIR:
			text = text % _money(property.choice_cost(choice, Config.get_section("properties")))
		buttons.add_child(_button(text, func() -> void: Rentals.decide(id, choice)))


func _money(amount: float) -> String:
	return tr("MONEY_SHORT") % BigNumber.from_float(amount).to_short_string()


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
	button.clip_text = true
	button.pressed.connect(action)
	return button
