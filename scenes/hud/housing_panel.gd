class_name HousingPanel
extends PanelContainer
## Panel de vivienda (HU-21): dónde vive y su renta, las viviendas del barrio para alquilar o
## comprar, y las mejoras de la casa. Solo envía comandos a Housing.

## Se tocó "Propiedades para arrendar" (HU-40).
signal rentals_requested

const PERCENT: float = 100.0
const HEADER_FONT_SIZE: int = 32
const NAME_FONT_SIZE: int = 28
const DETAIL_FONT_SIZE: int = 24
const DETAIL_COLOR: Color = Color(0.75, 0.78, 0.85)
const HEADER_COLOR: Color = Color(1.0, 0.85, 0.4)
const BUTTON_SIZE: Vector2 = Vector2(0, 72)
const BUTTON_FONT_SIZE: int = 24
## Texto del efecto de cada mejora de la casa.
const HOME_EFFECT_KEYS: Dictionary[UpgradeTrack.Stat, String] = {
	UpgradeTrack.Stat.XP: "HOME_EFFECT_XP",
	UpgradeTrack.Stat.REPAIR: "HOME_EFFECT_REPAIR",
	UpgradeTrack.Stat.DISPATCH: "HOME_EFFECT_OFFICE",
}
## Con el panel abierto, los cambios de dinero se reflejan a lo más una vez por segundo.
const REFRESH_INTERVAL_S: float = 1.0

var _dirty: bool = false
var _since_refresh: float = 0.0


func _ready() -> void:
	hide()
	%HousingTitle.text = tr("HOUSING_TITLE")
	%HousingClose.text = tr("CLOSE")
	%HousingClose.pressed.connect(hide)
	EventBus.money_changed.connect(func(_total: BigNumber) -> void: _dirty = true)
	EventBus.home_changed.connect(func(_home_id: String) -> void: _dirty = true)


## Abre el panel con los datos actuales.
func open() -> void:
	_refresh()
	show()


func _process(delta: float) -> void:
	_since_refresh += delta
	if visible and _dirty and _since_refresh >= REFRESH_INTERVAL_S:
		_refresh()


func _refresh() -> void:
	_dirty = false
	_since_refresh = 0.0
	%HousingInfo.text = _info_text()
	var list: VBoxContainer = %HousingList
	for child: Node in list.get_children():
		list.remove_child(child)
		child.queue_free()
	list.add_child(_label(tr("HOUSING_HOMES"), HEADER_FONT_SIZE, HEADER_COLOR))
	for home: HomeSpec in Housing.catalog().homes():
		list.add_child(_home_row(home))
	list.add_child(_button(tr("RENTALS_OPEN"), func() -> void: rentals_requested.emit()))
	list.add_child(_label(tr("HOUSING_UPGRADES"), HEADER_FONT_SIZE, HEADER_COLOR))
	for track: UpgradeTrack in Housing.upgrade_tree().tracks():
		list.add_child(_upgrade_row(track))


func _info_text() -> String:
	var home: HomeSpec = Housing.current_home()
	if home == null:
		return ""
	var text: String = tr("HOUSING_LIVES_IN") % tr(home.name_key)
	if Housing.is_owned(home.id):
		text += " · " + tr("HOUSING_OWNED")
	else:
		text += " · " + tr("HOUSING_RENT") % _money(Housing.rent_per_day())
	if GameState.home_rent_debt > 0.0:
		text += " · " + tr("HOUSING_DEBT") % _money(GameState.home_rent_debt)
	text += " · " + tr("HOUSING_DAY") % roundi(Config.get_float("housing", "day_minutes"))
	return text + "\n" + _effects_text()


## Efectos del barrio y del cuidado de la casa (HU-57).
func _effects_text() -> String:
	var home: HomeEffects = HomeLife.effects()
	var parts: Array[String] = []
	if home.near_hq:
		parts.append(tr("HOME_NEAR_HQ") % roundi(home.fleet_bonus() * PERCENT))
	if home.area == HomeEffects.Area.MINE:
		parts.append(tr("HOME_AREA_MINE"))
	elif home.area == HomeEffects.Area.RIVAL:
		parts.append(tr("HOME_AREA_RIVAL"))
	if home.neglected:
		parts.append(tr("HOME_NEGLECTED") % roundi(home.xp_penalty() * PERCENT))
	if parts.is_empty():
		return tr("HOME_NO_EFFECTS")
	return " · ".join(parts)


func _home_row(home: HomeSpec) -> VBoxContainer:
	var row: VBoxContainer = VBoxContainer.new()
	row.add_child(_label(tr(home.name_key), NAME_FONT_SIZE, Color.WHITE))
	row.add_child(_label(_prices_text(home), DETAIL_FONT_SIZE, DETAIL_COLOR))
	if home.id == GameState.home_id:
		row.add_child(_label(tr("HOUSING_HERE"), DETAIL_FONT_SIZE, HEADER_COLOR))
		if not home.is_for_sale() or Housing.is_owned(home.id):
			return row
	var buttons: HBoxContainer = HBoxContainer.new()
	if home.id != GameState.home_id and (home.is_for_rent() or Housing.is_owned(home.id)):
		var move: Button = _button(_move_text(home), _on_move_pressed.bind(home.id))
		move.disabled = Housing.check_move(home.id) != HomeCatalog.MoveCheck.OK
		buttons.add_child(move)
	if home.is_for_sale() and not Housing.is_owned(home.id):
		var buy: Button = _button(
			tr("HOUSING_BUY") % _money(home.buy_cost), _on_buy_pressed.bind(home.id)
		)
		buy.disabled = Housing.check_buy(home.id) != HomeCatalog.BuyCheck.OK
		buttons.add_child(buy)
	row.add_child(buttons)
	return row


func _prices_text(home: HomeSpec) -> String:
	if Housing.is_owned(home.id):
		return tr("HOUSING_OWNED")
	var parts: PackedStringArray = []
	if home.is_for_rent():
		parts.append(tr("HOUSING_RENT") % _money(home.rent_per_day))
	if home.is_for_sale():
		parts.append(tr("HOUSING_PRICE") % _money(home.buy_cost))
	return " · ".join(parts)


func _move_text(home: HomeSpec) -> String:
	if Housing.is_owned(home.id):
		return tr("HOUSING_MOVE_FREE")
	return tr("HOUSING_MOVE") % _money(home.rent_per_day)


func _upgrade_row(track: UpgradeTrack) -> VBoxContainer:
	var row: VBoxContainer = VBoxContainer.new()
	var level: int = Housing.upgrade_level(track.id)
	var title: String = tr("UPGRADE_LEVEL") % [tr(track.name_key), level, track.max_level]
	row.add_child(_label(title, NAME_FONT_SIZE, Color.WHITE))
	var percent: int = roundi(track.step * maxi(level, 1) * PERCENT)
	var key: String = HOME_EFFECT_KEYS.get(track.stat, "HOME_EFFECT_REPAIR")
	var effect: String = tr(key) % percent
	if level == 0:
		effect = tr("UPGRADE_NEXT") % effect
	row.add_child(_label(effect, DETAIL_FONT_SIZE, DETAIL_COLOR))
	var check: UpgradeTree.Check = Housing.check_upgrade(track.id)
	var button: Button = _button(_upgrade_text(track, check), _on_upgrade_pressed.bind(track.id))
	button.disabled = check != UpgradeTree.Check.OK
	row.add_child(button)
	return row


func _upgrade_text(track: UpgradeTrack, check: UpgradeTree.Check) -> String:
	if check == UpgradeTree.Check.MAXED:
		return tr("UPGRADE_MAXED")
	var required: UpgradeTrack = Housing.upgrade_tree().find(track.requires)
	if check == UpgradeTree.Check.LOCKED and required != null:
		return tr("UPGRADE_LOCKED") % tr(required.name_key)
	return tr("UPGRADE_BUY") % Housing.upgrade_cost(track.id).to_short_string()


func _label(text: String, font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _button(text: String, action: Callable) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = BUTTON_SIZE
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", BUTTON_FONT_SIZE)
	button.pressed.connect(action)
	return button


func _money(amount: float) -> String:
	return BigNumber.from_float(amount).to_short_string()


func _on_move_pressed(home_id: String) -> void:
	Housing.move_to(home_id)
	_refresh()


func _on_buy_pressed(home_id: String) -> void:
	Housing.buy(home_id)
	_refresh()


func _on_upgrade_pressed(track_id: String) -> void:
	Housing.buy_upgrade(track_id)
	_refresh()
