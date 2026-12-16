class_name UpgradePanel
extends PanelContainer
## Panel de mejoras (del taxi propio en HU-20, de la empresa en HU-31): cada rama con su nivel,
## lo que cambia y el botón para mejorar. Solo envía comandos al gestor que vende (UpgradeShop).

const PERCENT: float = 100.0
const NAME_FONT_SIZE: int = 30
const EFFECT_FONT_SIZE: int = 24
const EFFECT_COLOR: Color = Color(0.75, 0.78, 0.85)
const BUTTON_SIZE: Vector2 = Vector2(0, 80)
const BUTTON_FONT_SIZE: int = 26
## Texto del efecto de cada tipo de rama (el tanque va aparte: muestra litros).
const EFFECT_KEYS: Dictionary[UpgradeTrack.Stat, String] = {
	UpgradeTrack.Stat.SPEED: "UPGRADE_EFFECT_SPEED",
	UpgradeTrack.Stat.FUEL: "UPGRADE_EFFECT_FUEL",
	UpgradeTrack.Stat.WEAR: "UPGRADE_EFFECT_WEAR",
	UpgradeTrack.Stat.DISPATCH: "UPGRADE_EFFECT_DISPATCH",
	UpgradeTrack.Stat.DRIVER_SPEED: "UPGRADE_EFFECT_DRIVER_SPEED",
	UpgradeTrack.Stat.SALARY: "UPGRADE_EFFECT_SALARY",
	UpgradeTrack.Stat.CENTRAL: "UPGRADE_EFFECT_CENTRAL",
	UpgradeTrack.Stat.FARE: "UPGRADE_EFFECT_FARE",
	UpgradeTrack.Stat.STAFF_COST: "UPGRADE_EFFECT_STAFF_COST",
}
## Ramas cuyo efecto es una cantidad y no un porcentaje: clave del texto.
const AMOUNT_KEYS: Dictionary[UpgradeTrack.Stat, String] = {
	UpgradeTrack.Stat.TANK: "UPGRADE_EFFECT_TANK",
	UpgradeTrack.Stat.OFFLINE_HOURS: "UPGRADE_EFFECT_OFFLINE_HOURS",
	UpgradeTrack.Stat.START_MONEY: "UPGRADE_EFFECT_START_MONEY",
}

var _buttons: Dictionary[String, Button] = {}
var _shop: UpgradeShop = null


func _ready() -> void:
	hide()
	%UpgradeClose.text = tr("CLOSE")
	%UpgradeClose.pressed.connect(hide)
	EventBus.money_changed.connect(func(_total: BigNumber) -> void: _refresh_buttons_if_open())
	EventBus.influence_changed.connect(func(_total: int) -> void: _refresh_buttons_if_open())


## Abre las mejoras del taxi propio.
func open() -> void:
	open_for(Workshop, "UPGRADE_TITLE", "UPGRADE_HINT")


## Abre las mejoras de shop con el título y la ayuda de esas claves de texto.
func open_for(shop: UpgradeShop, title_key: String, hint_key: String) -> void:
	_shop = shop
	%UpgradeTitle.text = tr(title_key)
	%UpgradeHint.text = tr(hint_key)
	_rebuild()
	show()


func _refresh_buttons_if_open() -> void:
	if visible:
		_refresh_buttons()


func _rebuild() -> void:
	var list: VBoxContainer = %UpgradeList
	for child: Node in list.get_children():
		child.queue_free()
	_buttons.clear()
	for track: UpgradeTrack in _shop.tree().tracks():
		list.add_child(_new_row(track))
	_refresh_buttons()


func _new_row(track: UpgradeTrack) -> VBoxContainer:
	var row: VBoxContainer = VBoxContainer.new()
	var level: int = _shop.upgrade_level(track.id)
	row.add_child(
		_label(tr("UPGRADE_LEVEL") % [tr(track.name_key), level, track.max_level], NAME_FONT_SIZE)
	)
	var effect_text: String = _effect_text(track, level)
	if level == 0:
		effect_text = tr("UPGRADE_NEXT") % _effect_text(track, 1)
	var effect: Label = _label(effect_text, EFFECT_FONT_SIZE)
	effect.add_theme_color_override("font_color", EFFECT_COLOR)
	row.add_child(effect)
	var button: Button = Button.new()
	button.custom_minimum_size = BUTTON_SIZE
	button.add_theme_font_size_override("font_size", BUTTON_FONT_SIZE)
	button.pressed.connect(_on_upgrade_pressed.bind(track.id))
	row.add_child(button)
	_buttons[track.id] = button
	return row


func _label(text: String, font_size: int) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	return label


func _effect_text(track: UpgradeTrack, level: int) -> String:
	if AMOUNT_KEYS.has(track.stat):
		return tr(AMOUNT_KEYS[track.stat]) % (track.step * level)
	var key: String = EFFECT_KEYS.get(track.stat, "UPGRADE_EFFECT_WEAR")
	return tr(key) % roundi(track.step * level * PERCENT)


func _refresh_buttons() -> void:
	for track_id: String in _buttons:
		var button: Button = _buttons[track_id]
		var check: UpgradeTree.Check = _shop.check_upgrade(track_id)
		button.disabled = check != UpgradeTree.Check.OK
		button.text = _button_text(track_id, check)


func _button_text(track_id: String, check: UpgradeTree.Check) -> String:
	if check == UpgradeTree.Check.MAXED:
		return tr("UPGRADE_MAXED")
	if check == UpgradeTree.Check.NEEDS_HQ:
		var hq: int = _shop.tree().find(track_id).min_hq
		return tr("UPGRADE_NEEDS_HQ") % tr(Headquarters.rules().name_key(hq))
	if check == UpgradeTree.Check.NEEDS_LEVEL:
		return tr("UPGRADE_NEEDS_LEVEL") % _shop.tree().find(track_id).min_level
	if check == UpgradeTree.Check.LOCKED:
		var required: UpgradeTrack = _shop.tree().find(_shop.tree().find(track_id).requires)
		if required != null:
			return tr("UPGRADE_LOCKED") % tr(required.name_key)
	return _shop.cost_text(_shop.upgrade_cost(track_id))


func _on_upgrade_pressed(track_id: String) -> void:
	if _shop.buy_upgrade(track_id):
		_rebuild()
