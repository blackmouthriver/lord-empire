class_name FleetPanel
extends PanelContainer
## Panel de la flotilla (HU-22): comprar carros, contratar conductores, ver cómo va cada uno y
## despedirlos. Solo envía comandos al gestor Fleet. Desde aquí se abren las mejoras de la
## empresa (HU-31). Al contratar se elige entre los candidatos del día (HU-52). Desde aquí se le
## da el taxi del jugador a un conductor o se vuelve a manejar (HU-54).

## Se tocó "Mejoras de la empresa".
signal company_requested

const ROW_FONT_SIZE: int = 26
const FIRE_FONT_COLOR: Color = Color(1, 0.55, 0.5)
const FIRE_BUTTON_SIZE: Vector2 = Vector2(180, 72)

var _row_labels: Array[Label] = []
## true mientras se muestran los candidatos en lugar de los conductores.
var _choosing: bool = false

## Vuelve a armar el panel sin perder un toque (ver RefreshGate).
var _gate: RefreshGate

@onready var _status: Label = %FleetStatus
@onready var _detail: Label = %FleetDetail
@onready var _buy: Button = %FleetAction
@onready var _hire: Button = %FleetHire
@onready var _chauffeur: Button = %FleetChauffeur
@onready var _list: VBoxContainer = %DriverList


func _ready() -> void:
	_gate = RefreshGate.attach(self, _refresh)
	hide()
	%FleetTitle.text = tr("FLEET_TITLE")
	%FleetClose.text = tr("CLOSE")
	%FleetClose.pressed.connect(hide)
	_hire.text = tr("FLEET_HIRE")
	%FleetCompany.text = tr("COMPANY_BUTTON")
	%FleetCompany.pressed.connect(func() -> void: company_requested.emit())
	_buy.pressed.connect(_on_buy_pressed)
	_hire.pressed.connect(_on_hire_pressed)
	_chauffeur.pressed.connect(_on_chauffeur_pressed)
	EventBus.chauffeur_changed.connect(func(_active: bool) -> void: _refresh_if_open())
	EventBus.money_changed.connect(func(_total: BigNumber) -> void: _refresh_buttons_if_open())
	EventBus.driver_left.connect(func(_fired: bool) -> void: _refresh_if_open())
	EventBus.driver_unpaid.connect(_refresh_if_open)
	EventBus.driver_promoted.connect(func(_name: String, _tier: int) -> void: _refresh_if_open())


## Abre el panel con los datos actuales.
func open() -> void:
	_choosing = false
	_refresh()
	show()


func _process(_delta: float) -> void:
	if not visible or _choosing:
		return
	for index: int in mini(_row_labels.size(), Fleet.driver_count()):
		_row_labels[index].text = _driver_row(index)


func _refresh_if_open() -> void:
	if visible:
		_gate.request()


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
	var free_cars: int = cars - Chauffeur.fleet_drivers()
	if not GameState.car_owned:
		_detail.text = tr("FLEET_NEEDS_OWN")
	elif free_cars > 0:
		_detail.text = tr("FLEET_NO_DRIVER") % free_cars
	elif cars >= Fleet.max_cars():
		_detail.text = tr("FLEET_MAX_CARS")
	else:
		_detail.text = tr("FLEET_BUY_HINT")
	_buy.visible = cars < Fleet.max_cars()
	_buy.text = tr("FLEET_BUY_CAR") % Fleet.car_cost().to_short_string()
	_buy.disabled = not Fleet.can_buy_car()
	# Siempre visible: sin carro libre dice qué falta en vez de desaparecer.
	_hire.disabled = free_cars <= 0 and not _choosing
	_hire.text = tr("FLEET_BACK") if _choosing else tr("FLEET_HIRE")
	if _hire.disabled:
		_hire.text = tr("FLEET_HIRE_NEED_CAR")
	_refresh_chauffeur()


## Botón del taxi del jugador (HU-54): darlo a un conductor, volver a manejar o qué falta.
func _refresh_chauffeur() -> void:
	_chauffeur.visible = GameState.car_owned and not _choosing
	_chauffeur.disabled = false
	if Chauffeur.has_driver():
		_chauffeur.text = tr("CHAUFFEUR_TAKE_WHEEL")
	elif not Chauffeur.is_unlocked():
		var rules: ChauffeurRules = Chauffeur.rules()
		var stage: String = tr("STAGE_TITLE_%d" % (rules.min_stage + 1))
		_chauffeur.text = tr("CHAUFFEUR_LOCKED") % [stage, rules.min_drivers]
		_chauffeur.disabled = true
	else:
		_chauffeur.text = tr("CHAUFFEUR_ASSIGN")
		_chauffeur.disabled = not Chauffeur.can_assign()


func _rebuild_rows() -> void:
	for child: Node in _list.get_children():
		child.queue_free()
	_row_labels.clear()
	if _choosing:
		var candidates: Array[DriverProfile] = Recruiting.candidates()
		for index: int in candidates.size():
			_list.add_child(_candidate_row(index, candidates[index]))
		return
	for index: int in Fleet.driver_count():
		_list.add_child(_new_row(index))


## Candidato del día (HU-52): nombre, nivel, rendimiento, velocidad, salario y "Contratar".
func _candidate_row(index: int, candidate: DriverProfile) -> HBoxContainer:
	var tiers: DriverTiers = Recruiting.tiers()
	var row: HBoxContainer = HBoxContainer.new()
	var label: Label = Label.new()
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", ROW_FONT_SIZE)
	var efficiency: float = Fleet.driver_settings()["efficiency"] + tiers.efficiency(candidate.tier)
	label.text = (
		tr("FLEET_CANDIDATE")
		% [
			candidate.name,
			tr(tiers.name_key(candidate.tier)),
			roundi(clampf(efficiency, 0.0, 1.0) * 100.0),
			roundi(tiers.speed(candidate.tier) * 100.0),
			BigNumber.from_float(Recruiting.salary_for(candidate.tier)).to_short_string(),
		]
	)
	var hire: Button = Button.new()
	hire.text = tr("FLEET_HIRE_ONE")
	hire.custom_minimum_size = FIRE_BUTTON_SIZE
	hire.add_theme_font_size_override("font_size", ROW_FONT_SIZE)
	hire.pressed.connect(_on_candidate_pressed.bind(index))
	row.add_child(label)
	row.add_child(hire)
	return row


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
	var profile: DriverProfile = GameState.drivers[index].profile
	var who: String = profile.name
	if who.is_empty():
		who = tr("FLEET_DRIVER_N") % (index + 1)
	var tier: String = tr(Recruiting.tiers().name_key(profile.tier))
	return tr("FLEET_DRIVER_ROW") % [who, tier, _driver_status(index)]


func _driver_status(index: int) -> String:
	var seat: ChauffeurRules.Seat = GameState.drivers[index].seat
	if seat == ChauffeurRules.Seat.RESTING:
		return tr("CHAUFFEUR_RESTING")
	if seat == ChauffeurRules.Seat.OWN_TAXI:
		return tr("CHAUFFEUR_IN_YOUR_TAXI") % _work_status(index)
	return _work_status(index)


func _work_status(index: int) -> String:
	if Fleet.is_driver_unpaid(index):
		return tr("FLEET_DRIVER_UNPAID")
	if Fleet.is_driver_busy(index):
		return tr("FLEET_DRIVER_BUSY")
	return tr("FLEET_DRIVER_WAITING")


func _on_buy_pressed() -> void:
	Fleet.buy_car()
	_refresh()


func _on_hire_pressed() -> void:
	_choosing = not _choosing
	_refresh()


func _on_candidate_pressed(index: int) -> void:
	Recruiting.hire(index)
	_choosing = false
	_refresh()


func _on_chauffeur_pressed() -> void:
	if Chauffeur.has_driver():
		Chauffeur.take_wheel()
	else:
		Chauffeur.assign()
	_refresh()


func _on_fire_pressed(index: int) -> void:
	Fleet.fire_driver(index)
	_refresh()
