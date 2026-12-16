class_name OfflinePanel
extends ColorRect
## Ventana al volver al juego: cuánto dejó el conductor mientras no se jugaba (HU-12) y, aparte,
## los negocios con gerente (HU-38). Si hay taxis dañados, lo dice: su conductor cobró sin
## trabajar.

const SECONDS_PER_MINUTE: float = 60.0
const MINUTES_PER_HOUR: int = 60

@onready var _title: Label = %Title
@onready var _message: Label = %Message
@onready var _close_button: Button = %CloseButton


func _ready() -> void:
	hide()
	_title.text = tr("OFFLINE_TITLE")
	_close_button.text = tr("CLOSE")
	_close_button.pressed.connect(hide)
	EventBus.offline_earned.connect(_on_offline_earned)


func _on_offline_earned(net: float, seconds: float, shops: float) -> void:
	var time_text: String = duration_text(seconds)
	if not Fleet.has_driver():
		_message.text = ""
	elif net >= 0.0:
		_message.text = (
			tr("OFFLINE_EARNED") % [BigNumber.from_float(net).to_short_string(), time_text]
		)
	else:
		_message.text = (
			tr("OFFLINE_LOST") % [time_text, BigNumber.from_float(-net).to_short_string()]
		)
	if not is_zero_approx(shops):
		var key: String = "OFFLINE_SHOPS" if shops > 0.0 else "OFFLINE_SHOPS_LOST"
		var line: String = (
			tr(key) % [BigNumber.from_float(absf(shops)).to_short_string(), time_text]
		)
		_message.text = line if _message.text.is_empty() else _message.text + "\n\n" + line
	var broken: int = broken_taxis()
	if broken > 0:
		_message.text += "\n\n" + tr("OFFLINE_BROKEN") % broken
	show()


## Taxis de la flotilla dañados (HU-53): su conductor cobra sin trabajar, así que explican una
## pérdida mientras no se jugaba.
static func broken_taxis() -> int:
	var count: int = 0
	for index: int in Fleet.driver_count():
		if Maintenance.is_broken(index):
			count += 1
	return count


## Tiempo legible: "45 min" o "1 h 30 min".
func duration_text(seconds: float) -> String:
	var minutes: int = roundi(seconds / SECONDS_PER_MINUTE)
	if minutes < MINUTES_PER_HOUR:
		return tr("DURATION_MINUTES") % minutes
	return tr("DURATION_HOURS") % [minutes / MINUTES_PER_HOUR, minutes % MINUTES_PER_HOUR]
