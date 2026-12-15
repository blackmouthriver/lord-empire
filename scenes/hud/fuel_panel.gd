class_name FuelPanel
extends PanelContainer
## Panel de gasolina: en la gasolinera ofrece llenar el tanque; sin gasolina ofrece la grúa.
##
## Solo muestra y envía comandos al gestor Economy; nunca cambia el estado.

const MINUTES_PER_HOUR: int = 60
const SECONDS_PER_MINUTE: float = 60.0

@onready var _message: Label = %FuelMessage
@onready var _action: Button = %FuelAction


func _ready() -> void:
	hide()
	_action.pressed.connect(_on_action_pressed)
	EventBus.fuel_changed.connect(func(_liters: float) -> void: refresh())
	EventBus.money_changed.connect(func(_total: BigNumber) -> void: refresh())
	EventBus.taxi_arrived.connect(func(_node_id: int) -> void: refresh())
	EventBus.taxi_route_changed.connect(func(_points: PackedVector2Array) -> void: refresh())
	EventBus.taxi_out_of_fuel.connect(refresh)
	EventBus.taxi_towed.connect(func(_node_id: int) -> void: refresh())
	%RefreshTimer.timeout.connect(refresh)
	refresh()


## Vuelve a mirar el estado y muestra lo que corresponde (o se esconde).
func refresh() -> void:
	if GameState.stranded:
		_show_tow()
	elif Economy.is_at_gas_station() and not Economy.refill_cost().is_zero():
		_show_refill()
	else:
		hide()


func _show_refill() -> void:
	var can_pay: bool = Economy.can_refill()
	_message.text = tr("GAS_STATION") if can_pay else tr("FUEL_NO_MONEY")
	_action.text = tr("FUEL_BUY") % Economy.refill_cost().to_short_string()
	_action.disabled = not can_pay
	show()


func _show_tow() -> void:
	_message.text = tr("OUT_OF_FUEL")
	_action.disabled = false
	match Economy.tow_option():
		FuelRules.TowOption.PAID:
			_action.text = (
				tr("TOW_PAID")
				% BigNumber.from_float(Config.get_float("fuel", "tow_cost")).to_short_string()
			)
		FuelRules.TowOption.FREE:
			_action.text = tr("TOW_FREE")
		_:
			var minutes: int = ceili(Economy.seconds_until_free_tow() / SECONDS_PER_MINUTE)
			_action.text = tr("TOW_WAIT") % [minutes / MINUTES_PER_HOUR, minutes % MINUTES_PER_HOUR]
			_action.disabled = true
	show()


func _on_action_pressed() -> void:
	if GameState.stranded:
		Economy.request_tow()
	else:
		Economy.refill()
	refresh()
