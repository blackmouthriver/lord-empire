class_name UpgradePanel
extends PanelContainer
## Panel de mejoras del taxi propio (HU-20): cada rama con su nivel, lo que cambia y el botón
## para mejorar. Solo envía comandos a Garage.

const PERCENT: float = 100.0
const NAME_FONT_SIZE: int = 30
const EFFECT_FONT_SIZE: int = 24
const EFFECT_COLOR: Color = Color(0.75, 0.78, 0.85)
const BUTTON_SIZE: Vector2 = Vector2(0, 80)
const BUTTON_FONT_SIZE: int = 26

var _buttons: Dictionary[String, Button] = {}


func _ready() -> void:
	hide()
	%UpgradeTitle.text = tr("UPGRADE_TITLE")
	%UpgradeHint.text = tr("UPGRADE_HINT")
	%UpgradeClose.text = tr("CLOSE")
	%UpgradeClose.pressed.connect(hide)
	EventBus.money_changed.connect(func(_total: BigNumber) -> void: _refresh_buttons_if_open())


## Abre el panel con los datos actuales.
func open() -> void:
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
	for track: UpgradeTrack in Workshop.tree().tracks():
		list.add_child(_new_row(track))
	_refresh_buttons()


func _new_row(track: UpgradeTrack) -> VBoxContainer:
	var row: VBoxContainer = VBoxContainer.new()
	var level: int = Workshop.upgrade_level(track.id)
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
	var percent: int = roundi(track.step * level * PERCENT)
	match track.stat:
		UpgradeTrack.Stat.SPEED:
			return tr("UPGRADE_EFFECT_SPEED") % percent
		UpgradeTrack.Stat.TANK:
			return tr("UPGRADE_EFFECT_TANK") % (track.step * level)
		UpgradeTrack.Stat.FUEL:
			return tr("UPGRADE_EFFECT_FUEL") % percent
	return tr("UPGRADE_EFFECT_WEAR") % percent


func _refresh_buttons() -> void:
	for track_id: String in _buttons:
		var button: Button = _buttons[track_id]
		var check: UpgradeTree.Check = Workshop.check_upgrade(track_id)
		button.disabled = check != UpgradeTree.Check.OK
		button.text = _button_text(track_id, check)


func _button_text(track_id: String, check: UpgradeTree.Check) -> String:
	if check == UpgradeTree.Check.MAXED:
		return tr("UPGRADE_MAXED")
	if check == UpgradeTree.Check.LOCKED:
		var required: UpgradeTrack = Workshop.tree().find(Workshop.tree().find(track_id).requires)
		if required != null:
			return tr("UPGRADE_LOCKED") % tr(required.name_key)
	return tr("UPGRADE_BUY") % Workshop.upgrade_cost(track_id).to_short_string()


func _on_upgrade_pressed(track_id: String) -> void:
	if Workshop.buy_upgrade(track_id):
		_rebuild()
