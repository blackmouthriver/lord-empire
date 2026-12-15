class_name CarPanel
extends PanelContainer
## Panel del taxi: desgaste y reparación (HU-07). Si el taxi se averió, ofrece repararlo o, sin
## dinero, la reparación de emergencia. Solo envía comandos al gestor Garage.

const PERCENT: float = 100.0

@onready var _status: Label = %CarStatus
@onready var _detail: Label = %CarDetail
@onready var _action: Button = %CarAction


func _ready() -> void:
	hide()
	%CarTitle.text = tr("CAR_TITLE")
	%CarClose.text = tr("CLOSE")
	%CarClose.pressed.connect(hide)
	_action.pressed.connect(_on_action_pressed)
	EventBus.money_changed.connect(func(_total: BigNumber) -> void: _refresh_if_open())
	EventBus.wear_changed.connect(func(_wear: float) -> void: _refresh_if_open())


## Abre el panel con los datos actuales.
func open() -> void:
	_refresh()
	show()


func _refresh_if_open() -> void:
	if visible:
		_refresh()


func _refresh() -> void:
	var percent: int = roundi(GameState.wear * PERCENT)
	_status.text = tr("WEAR_BROKEN_TITLE") if GameState.broken else tr("WEAR_LEVEL") % percent
	if GameState.broken:
		_detail.text = tr("WEAR_BROKEN")
	elif Garage.is_risky():
		_detail.text = tr("WEAR_WARNING")
	else:
		_detail.text = tr("WEAR_OK")
	if Garage.needs_emergency_repair():
		_action.text = tr("WEAR_EMERGENCY_REPAIR")
		_action.disabled = false
		return
	var cost: BigNumber = Garage.repair_cost()
	_action.text = tr("WEAR_REPAIR") % cost.to_short_string()
	_action.disabled = not Garage.can_repair()


func _on_action_pressed() -> void:
	if Garage.needs_emergency_repair():
		Garage.emergency_repair()
	else:
		Garage.repair()
	_refresh()
