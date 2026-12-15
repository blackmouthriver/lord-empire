class_name FleetPanel
extends PanelContainer
## Panel de la flotilla (HU-22): comprar carros, contratar conductores, ver cómo va cada uno y
## despedirlos. Solo envía comandos al gestor Fleet. Desde aquí se abren las mejoras de la
## empresa (HU-31).

## Se tocó "Mejoras de la empresa".
signal company_requested

const ROW_FONT_SIZE: int = 26
const FIRE_FONT_COLOR: Color = Color(1, 0.55, 0.5)
const FIRE_BUTTON_SIZE: Vector2 = Vector2(180, 72)

var _row_labels: Array[Label] = []

@onready var _status: Label = %FleetStatus
@onready var _detail: Label = %FleetDetail
@onready var _buy: Button = %FleetAction
@onready var _hire: Button = %FleetHire
@onready var _list: VBoxContainer = %DriverList


func _ready() -> void:
	hide()
	%FleetTitle.text = tr("FLEET_TITLE")
	%FleetClose.text = tr("CLOSE")
	%FleetClose.pressed.connect(hide)
	_hire.text = tr("FLEET_HIRE")
	%FleetCompany.text = tr("COMPANY_BUTTON")
	%FleetCompany.pressed.connect(func() -> void: company_requested.emit())
	_buy.pressed.connect(_on_buy_pressed)
	_hire.pressed.connect(_on_hire_pressed)
	EventBus.money_changed.connect(func(_total: BigNumber) -> void: _refresh_buttons_if_open())
	EventBus.driver_left.connect(func(_fired: bool) -> void: _refresh_if_open())
	EventBus.driver_unpaid.connect(_refresh_if_open)


## Abre el panel con los datos actuales.
func open() -> void:
	_refresh()
	show()


func _process(_delta: float) -> void:
	if not visible:
		return
	for index: int in mini(_row_labels.size(), Fleet.driver_count()):
		_row_labels[index].text = _driver_row(index)


func _refresh_if_open() -> void:
	if visible:
		_refresh()


func _refresh_buttons_if_open() -> void:
	if visible:
		_refresh_buttons()


func _refresh() -> void:
	var cars: int = GameState.fleet_cars
	var drivers: int = Fleet.driver_count()
	if cars == 0:
		_status.text = tr("FLEET_ONE_CAR")
	else:
		_status.text = tr("FLEET_SUMMARY") % [cars, Fleet.max_cars(), drivers]
	_refresh_buttons()
	_rebuild_rows()


func _refresh_buttons() -> void:
	var cars: int = GameState.fleet_cars
	var free_cars: int = cars - Fleet.driver_count()
	var salary: String = BigNumber.from_float(Fleet.salary_per_hour()).to_short_string()
	if not GameState.car_owned:
		_detail.text = tr("FLEET_NEEDS_OWN")
	elif free_cars > 0:
		_detail.text = tr("FLEET_NO_DRIVER") % free_cars + " · " + tr("FLEET_SALARY") % salary
	elif cars >= Fleet.max_cars():
		_detail.text = tr("FLEET_MAX_CARS")
	else:
		_detail.text = tr("FLEET_BUY_HINT")
	_buy.visible = cars < Fleet.max_cars()
	_buy.text = tr("FLEET_BUY_CAR") % Fleet.car_cost().to_short_string()
	_buy.disabled = not Fleet.can_buy_car()
	_hire.visible = free_cars > 0


func _rebuild_rows() -> void:
	for child: Node in _list.get_children():
		child.queue_free()
	_row_labels.clear()
	for index: int in Fleet.driver_count():
		_list.add_child(_new_row(index))


func _new_row(index: int) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	var label: Label = Label.new()
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", ROW_FONT_SIZE)
	label.text = _driver_row(index)
	var fire: Button = Button.new()
	fire.text = tr("FLEET_FIRE")
	fire.custom_minimum_size = FIRE_BUTTON_SIZE
	fire.add_theme_font_size_override("font_size", ROW_FONT_SIZE)
	fire.add_theme_color_override("font_color", FIRE_FONT_COLOR)
	fire.pressed.connect(_on_fire_pressed.bind(index))
	row.add_child(label)
	row.add_child(fire)
	_row_labels.append(label)
	return row


func _driver_row(index: int) -> String:
	return tr("FLEET_DRIVER_ROW") % [index + 1, _driver_status(index)]


func _driver_status(index: int) -> String:
	if Fleet.is_driver_unpaid(index):
		return tr("FLEET_DRIVER_UNPAID")
	if Fleet.is_driver_busy(index):
		return tr("FLEET_DRIVER_BUSY")
	return tr("FLEET_DRIVER_WAITING")


func _on_buy_pressed() -> void:
	Fleet.buy_car()
	_refresh()


func _on_hire_pressed() -> void:
	Fleet.hire_driver()
	_refresh()


func _on_fire_pressed(index: int) -> void:
	Fleet.fire_driver(index)
	_refresh()
