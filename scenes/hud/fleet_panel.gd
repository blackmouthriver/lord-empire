class_name FleetPanel
extends PanelContainer
## Panel de la flotilla: comprar el segundo carro, contratar o despedir al conductor y ver
## cómo va. Solo envía comandos al gestor Fleet.

@onready var _status: Label = %FleetStatus
@onready var _detail: Label = %FleetDetail
@onready var _action: Button = %FleetAction
@onready var _fire: Button = %FleetFire


func _ready() -> void:
	hide()
	%FleetTitle.text = tr("FLEET_TITLE")
	%FleetClose.text = tr("CLOSE")
	%FleetClose.pressed.connect(hide)
	_fire.text = tr("FLEET_FIRE")
	_action.pressed.connect(_on_action_pressed)
	_fire.pressed.connect(_on_fire_pressed)
	EventBus.money_changed.connect(func(_total: BigNumber) -> void: _refresh_if_open())
	EventBus.driver_left.connect(func(_fired: bool) -> void: _refresh_if_open())
	EventBus.driver_unpaid.connect(_refresh_if_open)


## Abre el panel con los datos actuales.
func open() -> void:
	_refresh()
	show()


func _process(_delta: float) -> void:
	if visible and Fleet.has_driver():
		_status.text = _driver_status()


func _refresh_if_open() -> void:
	if visible:
		_refresh()


func _refresh() -> void:
	var salary: String = BigNumber.from_float(Fleet.salary_per_hour()).to_short_string()
	_fire.visible = Fleet.has_driver()
	if not GameState.has_second_car:
		_status.text = tr("FLEET_ONE_CAR")
		_detail.text = tr("FLEET_BUY_HINT") if GameState.car_owned else tr("FLEET_NEEDS_OWN")
		_action.text = tr("FLEET_BUY_CAR") % Fleet.second_car_cost().to_short_string()
		_action.visible = true
		_action.disabled = not Fleet.can_buy_second_car()
	elif not Fleet.has_driver():
		_status.text = tr("FLEET_NO_DRIVER")
		_detail.text = tr("FLEET_SALARY") % salary
		_action.text = tr("FLEET_HIRE")
		_action.visible = true
		_action.disabled = not Fleet.can_hire()
	else:
		_status.text = _driver_status()
		_detail.text = tr("FLEET_SALARY") % salary
		_action.visible = false


func _driver_status() -> String:
	if Fleet.is_driver_unpaid():
		return tr("FLEET_DRIVER_UNPAID")
	if Fleet.is_driver_busy():
		return tr("FLEET_DRIVER_BUSY")
	return tr("FLEET_DRIVER_WAITING")


func _on_action_pressed() -> void:
	if not GameState.has_second_car:
		Fleet.buy_second_car()
	else:
		Fleet.hire_driver()
	_refresh()


func _on_fire_pressed() -> void:
	Fleet.fire_driver()
	_refresh()
