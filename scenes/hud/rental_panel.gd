class_name RentalPanel
extends ColorRect
## Agencia de alquiler (HU-18): los taxis del más barato al más caro. Los que no alcanzan se
## ven con candado y lo que falta. Solo envía comandos al gestor Garage.

const PERCENT: float = 100.0
const CAR_BUTTON_MIN_SIZE: Vector2 = Vector2(0.0, 150.0)
const CAR_FONT_SIZE: int = 26
const LINE_BREAK: String = "\n"

## Vuelve a armar el panel sin perder un toque (ver RefreshGate).
var _gate: RefreshGate

@onready var _list: VBoxContainer = %CarList
@onready var _close: Button = %RentalClose
@onready var _note: Label = %RentalNote


func _ready() -> void:
	_gate = RefreshGate.attach(self, _refresh)
	hide()
	%RentalTitle.text = tr("RENTAL_TITLE")
	_close.text = tr("CLOSE")
	_close.pressed.connect(hide)
	EventBus.money_changed.connect(func(_total: BigNumber) -> void: _refresh_if_open())


## Abre la agencia. Sin taxi no se puede cerrar: hay que alquilar uno para empezar.
func open() -> void:
	_refresh()
	show()


func _refresh_if_open() -> void:
	if visible:
		_gate.request()


func _refresh() -> void:
	_close.visible = Garage.has_car()
	_note.text = tr("RENTAL_NOTE_FIRST") if not Garage.has_car() else tr("RENTAL_NOTE_SWITCH")
	for child: Node in _list.get_children():
		child.queue_free()
	for spec: CarSpec in Garage.catalog().cars():
		_list.add_child(_car_button(spec))


func _car_button(spec: CarSpec) -> Button:
	var button: Button = Button.new()
	button.custom_minimum_size = CAR_BUTTON_MIN_SIZE
	button.add_theme_font_size_override("font_size", CAR_FONT_SIZE)
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var check: CarCatalog.RentCheck = Garage.check_rent(spec.id)
	var lines: PackedStringArray = [tr(spec.name_key), _stats(spec), _status(spec, check)]
	button.text = LINE_BREAK.join(lines)
	button.disabled = check != CarCatalog.RentCheck.OK
	button.pressed.connect(func() -> void: _on_car_pressed(spec.id))
	return button


func _stats(spec: CarSpec) -> String:
	var reference: float = Garage.catalog().cheapest().seconds_per_unit
	return (
		tr("RENTAL_STATS")
		% [
			roundi(spec.speed_ratio(reference) * PERCENT),
			spec.tank_liters,
			BigNumber.from_float(spec.rent_per_minute).to_short_string(),
		]
	)


func _status(spec: CarSpec, check: CarCatalog.RentCheck) -> String:
	var fee: String = BigNumber.from_float(spec.entry_fee).to_short_string()
	match check:
		CarCatalog.RentCheck.SAME_CAR:
			return tr("RENTAL_CURRENT")
		CarCatalog.RentCheck.IN_DEBT:
			return tr("RENTAL_IN_DEBT")
		CarCatalog.RentCheck.NO_MONEY:
			var missing: float = spec.entry_fee - GameState.money.to_float()
			return tr("RENTAL_LOCKED") % [fee, BigNumber.from_float(missing).to_short_string()]
		_:
			return tr("RENTAL_RENT") % fee


func _on_car_pressed(car_id: String) -> void:
	if Garage.rent(car_id):
		hide()
