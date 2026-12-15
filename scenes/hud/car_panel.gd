class_name CarPanel
extends PanelContainer
## Panel del taxi: modelo y renta (HU-18), desgaste y reparación (HU-07) y acceso a las
## mejoras (HU-20). Si el taxi se averió, ofrece repararlo o, sin dinero, la reparación de
## emergencia. Solo envía comandos a Garage.

signal agency_requested
## Se pidió abrir las mejoras del taxi propio (HU-20).
signal upgrades_requested

const PERCENT: float = 100.0

@onready var _info: Label = %CarInfo
@onready var _status: Label = %CarStatus
@onready var _detail: Label = %CarDetail
@onready var _action: Button = %CarAction


func _ready() -> void:
	hide()
	%CarTitle.text = tr("CAR_TITLE")
	%CarClose.text = tr("CLOSE")
	%CarClose.pressed.connect(hide)
	_action.pressed.connect(_on_action_pressed)
	%CarAgency.text = tr("CAR_AGENCY")
	%CarAgency.pressed.connect(func() -> void: agency_requested.emit())
	%CarBuy.pressed.connect(_on_buy_pressed)
	%CarUpgrades.text = tr("CAR_UPGRADES")
	%CarUpgrades.pressed.connect(func() -> void: upgrades_requested.emit())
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
	var spec: CarSpec = Garage.current_spec()
	var rent: String = BigNumber.from_float(spec.rent_per_minute).to_short_string()
	_info.text = (
		tr("CAR_INFO_OWN") if GameState.car_owned else tr("CAR_INFO") % [tr(spec.name_key), rent]
	)
	%CarAgency.visible = not GameState.car_owned
	%CarUpgrades.visible = GameState.car_owned
	%CarBuy.visible = not GameState.car_owned
	%CarBuy.text = tr("CAR_BUY_OWN") % Garage.own_taxi_cost().to_short_string()
	%CarBuy.disabled = not Garage.can_buy_own_taxi()
	var block: String = Garage.own_taxi_block_key()
	if not GameState.car_owned and not block.is_empty():
		_info.text += "\n" + tr(block)
	if GameState.rent_debt > 0.0:
		_info.text += (
			"\n" + tr("CAR_DEBT") % BigNumber.from_float(GameState.rent_debt).to_short_string()
		)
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


func _on_buy_pressed() -> void:
	if Garage.buy_own_taxi():
		hide()


func _on_action_pressed() -> void:
	if Garage.needs_emergency_repair():
		Garage.emergency_repair()
	else:
		Garage.repair()
	_refresh()
