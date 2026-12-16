class_name GoalsPanel
extends PanelContainer
## Metas (HU-66, HU-67): el pase de temporada del mes con sus niveles (gratis se cobra; premium
## bloqueado hasta la tienda) y los logros con su avance, más los cofres de cada etapa. Solo
## muestra y manda comandos a SeasonPass; se arma en código.

const PANEL_SIZE: Vector2 = Vector2(680.0, 1000.0)
const BACKGROUND: Color = Color(0.08, 0.1, 0.16, 0.97)
const TITLE_SIZE: int = 34
const TEXT_SIZE: int = 22
const SMALL_SIZE: int = 18
const BUTTON_HEIGHT: float = 64.0
const ROW_BUTTON_WIDTH: float = 150.0
const MARGIN: int = 22
const DONE_COLOR: Color = Color(0.55, 0.95, 0.55)
const LOCKED_COLOR: Color = Color(0.6, 0.62, 0.7)
const PREMIUM_COLOR: Color = Color(1.0, 0.82, 0.35)

var _tab: String = "pass"
var _header: Label
var _rows: VBoxContainer
## Vuelve a armar el panel sin perder un toque (ver RefreshGate).
var _gate: RefreshGate


func _ready() -> void:
	_gate = RefreshGate.attach(self, _refresh)
	hide()
	custom_minimum_size = PANEL_SIZE
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = BACKGROUND
	style.set_corner_radius_all(18)
	style.set_content_margin_all(MARGIN)
	add_theme_stylebox_override("panel", style)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	add_child(column)
	column.add_child(_label(tr("GOALS_TITLE"), TITLE_SIZE, Color.WHITE))
	var tabs: HBoxContainer = HBoxContainer.new()
	tabs.add_child(_button(tr("GOALS_PASS"), func() -> void: _show_tab("pass")))
	tabs.add_child(_button(tr("GOALS_ACHIEVEMENTS"), func() -> void: _show_tab("achievements")))
	column.add_child(tabs)
	_header = _label("", TEXT_SIZE, PREMIUM_COLOR)
	column.add_child(_header)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_rows = VBoxContainer.new()
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_theme_constant_override("separation", 8)
	scroll.add_child(_rows)
	column.add_child(scroll)
	column.add_child(_button(tr("CLOSE"), hide))
	EventBus.season_pass_changed.connect(_refresh_if_open)
	EventBus.achievement_unlocked.connect(func(_id: String) -> void: _refresh_if_open())


## Abre las metas en el pase.
func open() -> void:
	_tab = "pass"
	_refresh()
	show()
	set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)


func _show_tab(tab: String) -> void:
	_tab = tab
	_gate.request()


func _refresh_if_open() -> void:
	if visible:
		_gate.request()


func _refresh() -> void:
	for child: Node in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	if _tab == "pass":
		_fill_pass()
	else:
		_fill_achievements()


func _fill_pass() -> void:
	var rules: SeasonPassRules = SeasonPass.rules()
	if rules == null:
		return
	var level: int = SeasonPass.level()
	_header.text = (
		tr("PASS_HEADER") % [tr("MONTH_%d" % SeasonPass.month()), level, rules.level_count()]
	)
	var next: String = tr("PASS_MAX")
	if level < rules.level_count():
		next = tr("PASS_NEXT") % [SeasonPass.points_to_next(), level + 1]
	_rows.add_child(_label(next, SMALL_SIZE, Color.WHITE))
	_rows.add_child(_label(tr("PASS_HOW") % rules.points_per_challenge, SMALL_SIZE, LOCKED_COLOR))
	for number: int in range(1, rules.level_count() + 1):
		_rows.add_child(_pass_row(number))


func _pass_row(number: int) -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var texts: VBoxContainer = VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var free: String = tr("PASS_ROW") % [number, reward_text(SeasonPass.reward_for(number, false))]
	texts.add_child(_left(free, TEXT_SIZE, Color.WHITE))
	var premium: String = tr("PASS_PREMIUM") % reward_text(SeasonPass.reward_for(number, true))
	texts.add_child(_left(premium, SMALL_SIZE, PREMIUM_COLOR.darkened(0.2)))
	row.add_child(texts)
	var key: String = "PASS_LOCKED"
	if SeasonPass.is_claimed(number):
		key = "PASS_CLAIMED"
	elif SeasonPass.can_claim(number):
		key = "PASS_CLAIM"
	var button: Button = _button(tr(key), func() -> void: SeasonPass.claim(number))
	button.custom_minimum_size.x = ROW_BUTTON_WIDTH
	button.size_flags_horizontal = Control.SIZE_SHRINK_END
	button.disabled = key != "PASS_CLAIM"
	row.add_child(button)
	return row


func _fill_achievements() -> void:
	var rules: AchievementRules = Achievements.rules()
	if rules == null:
		return
	var done: int = GameState.achievements_done.size()
	_header.text = tr("ACH_HEADER") % [done, rules.specs().size()]
	for spec: AchievementRules.Spec in rules.specs():
		var finished: bool = Achievements.is_done(spec.id)
		var current: float = minf(Achievements.progress(spec), spec.goal)
		var text: String = (
			tr("ACH_ROW")
			% [tr(spec.name_key), _amount(current), _amount(spec.goal), reward_text(spec.reward)]
		)
		if finished:
			text = tr("ACH_DONE") % text
		_rows.add_child(_left(text, TEXT_SIZE, DONE_COLOR if finished else Color.WHITE))
	_rows.add_child(_label(tr("CHEST_TITLE"), TEXT_SIZE, PREMIUM_COLOR))
	for stage: int in range(1, Config.get_int_array("career", "stage_levels").size()):
		var chest: Reward = Achievements.chest_for(stage)
		if chest == null or chest.is_empty():
			continue
		var text: String = (
			tr("CHEST_ROW") % [tr("STAGE_TITLE_%d" % (stage + 1)), reward_text(chest)]
		)
		var opened: bool = Progress.stage() >= stage
		_rows.add_child(
			_left(
				tr("ACH_DONE") % text if opened else text,
				SMALL_SIZE,
				DONE_COLOR if opened else LOCKED_COLOR
			)
		)


## Texto corto de un premio: dinero, lingotes y pintura.
static func reward_text(reward: Reward) -> String:
	if reward == null:
		return ""
	var parts: PackedStringArray = []
	if reward.money > 0.0:
		parts.append(_tr("MONEY_SHORT") % BigNumber.from_float(reward.money).to_short_string())
	if reward.gold > 0:
		parts.append(_tr("GOLD_SHORT") % reward.gold)
	if not reward.paint.is_empty():
		parts.append(_tr("REWARD_PAINT") % _tr(GoldShop.rules().paint_name_key(reward.paint)))
	return " + ".join(parts)


static func _amount(value: float) -> String:
	return BigNumber.from_float(floorf(value)).to_short_string()


static func _tr(key: String) -> String:
	return TranslationServer.translate(key)


func _label(text: String, font_size: int, color: Color) -> Label:
	var label: Label = _left(text, font_size, color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


func _left(text: String, font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = 200.0
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _button(text: String, action: Callable) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0.0, BUTTON_HEIGHT)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.clip_text = true
	button.add_theme_font_size_override("font_size", TEXT_SIZE)
	button.pressed.connect(action)
	return button
