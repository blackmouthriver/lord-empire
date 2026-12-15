class_name TodayPanel
extends PanelContainer
## Panel "Hoy": recompensa diaria con su racha (HU-25) y, abajo, los retos del día (HU-26).
## Solo dibuja y envía comandos a Rewards.

const DAY_BOX_SIZE: Vector2 = Vector2(146.0, 96.0)
const DAY_FONT_SIZE: int = 22
const CLAIMED_COLOR: Color = Color(0.25, 0.55, 0.3)
const TODAY_COLOR: Color = Color(0.85, 0.6, 0.1)
const LATER_COLOR: Color = Color(0.22, 0.24, 0.3)

@onready var _days: GridContainer = %DailyDays
@onready var _claim: Button = %ClaimButton


func _ready() -> void:
	hide()
	%TodayTitle.text = tr("TODAY")
	%TodayClose.text = tr("CLOSE")
	%TodayClose.pressed.connect(hide)
	_claim.pressed.connect(func() -> void: Rewards.claim_daily())
	EventBus.daily_claimed.connect(func(_day: int) -> void: _refresh())
	EventBus.gold_changed.connect(func(_total: int) -> void: _refresh())


## Abre el panel con los datos al día.
func open() -> void:
	show()
	_refresh()


func _refresh() -> void:
	if not visible:
		return
	var current: int = Rewards.current_day()
	var available: bool = Rewards.can_claim_daily()
	%DailyTitle.text = tr("DAILY_TITLE") % current
	_build_days(current, available)
	_claim.disabled = not available
	_claim.text = tr("DAILY_CLAIM") if available else tr("DAILY_COME_BACK")
	if Rewards.is_clock_back():
		_claim.text = tr("DAILY_CLOCK_BACK")
	%GoldLabel.text = tr("GOLD_LABEL") % Rewards.gold()


func _build_days(current: int, available: bool) -> void:
	for child: Node in _days.get_children():
		child.queue_free()
	for day: int in range(1, Rewards.cycle_days() + 1):
		var claimed: bool = day < current or (day == current and not available)
		var color: Color = LATER_COLOR
		if claimed:
			color = CLAIMED_COLOR
		elif day == current:
			color = TODAY_COLOR
		_days.add_child(_day_box(day, Rewards.daily_reward_for(day), color))


func _day_box(day: int, reward: Reward, color: Color) -> PanelContainer:
	var box: PanelContainer = PanelContainer.new()
	box.custom_minimum_size = DAY_BOX_SIZE
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(10)
	box.add_theme_stylebox_override("panel", style)
	var label: Label = Label.new()
	label.add_theme_font_size_override("font_size", DAY_FONT_SIZE)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var prize: String = tr("MONEY_SHORT") % BigNumber.from_float(reward.money).to_short_string()
	if reward.gold > 0:
		prize += "\n" + tr("GOLD_SHORT") % reward.gold
	label.text = tr("DAILY_DAY") % day + "\n" + prize
	box.add_child(label)
	return box
