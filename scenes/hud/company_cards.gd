class_name CompanyCards
extends RefCounted
## Piezas del panel de empresas (HU-77 a HU-79): el tablero de hegemonía con la parte de la
## ciudad de cada empresa y su tendencia, y la ficha de cada empresa (fundación, barrios,
## negocios, carros, valor y barra de peligro). Solo leen datos de los gestores.

const TITLE_SIZE: int = 28
const TEXT_SIZE: int = 22
const SMALL_SIZE: int = 19
const NAME_TINT: float = 0.45
const PLAYER_COLOR: Color = Color(1.0, 0.8, 0.1)
const HINT_COLOR: Color = Color(0.72, 0.74, 0.82)
const DANGER_COLOR: Color = Color(1.0, 0.4, 0.35)
const UP_COLOR: Color = Color(0.55, 0.95, 0.55)
const LOGO_SIZE: Vector2 = Vector2(64.0, 64.0)
const NAME_WIDTH: float = 190.0
const SHARE_WIDTH: float = 110.0
## Cambios más chicos que esto no muestran flecha.
const TREND_EPSILON: float = 0.005


## Tablero de hegemonía: una barra por empresa con su parte de la ciudad y la flecha del día.
static func hegemony_board() -> Control:
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.add_child(UiKit.centered(_tr("HEGEMONY_TITLE"), TITLE_SIZE, Color.WHITE))
	var shares: PackedFloat32Array = CityRace.shares()
	var free: float = 1.0
	for index: int in shares.size():
		free -= shares[index]
		var rival: RivalCompany = Rivals.company(index - 1)
		var who: String = Founding.company_name() if index == 0 else _tr(rival.name_key)
		var color: Color = PLAYER_COLOR if index == 0 else rival.color.lerp(Color.WHITE, 0.2)
		box.add_child(_share_row(who, color, shares[index], CityRace.trend(index)))
	var free_text: String = _tr("HEGEMONY_FREE") % roundi(maxf(free, 0.0) * 100.0)
	box.add_child(UiKit.centered(free_text, SMALL_SIZE, HINT_COLOR))
	return box


## Ficha de la empresa del jugador.
static func player_card() -> Control:
	var card: VBoxContainer = _card()
	var top: HBoxContainer = HBoxContainer.new()
	if Founding.is_founded():
		var logo: CompanyLogo = CompanyLogo.new()
		logo.logo = Founding.logo()
		logo.custom_minimum_size = LOGO_SIZE
		top.add_child(logo)
	var texts: VBoxContainer = VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_child(UiKit.left(Founding.company_name(), TEXT_SIZE + 2, PLAYER_COLOR))
	var founded: String = _tr("COMPANY_NOT_FOUNDED")
	if Founding.is_founded():
		founded = _tr("COMPANY_FOUNDED_ON") % Founding.founded_text()
	texts.add_child(UiKit.left(founded, SMALL_SIZE, HINT_COLOR))
	top.add_child(texts)
	card.add_child(top)
	card.add_child(UiKit.left(_stats(-1), SMALL_SIZE, Color.WHITE))
	if GameState.player_standing.in_danger():
		var warning: String = _tr("PLAYER_DANGER") % CityRace.days_left()
		card.add_child(UiKit.left(warning, SMALL_SIZE, DANGER_COLOR))
		card.add_child(ShareBar.new(CityRace.player_danger(), DANGER_COLOR))
	return card


## Ficha de la empresa rival index; state es el texto de su estado (vencida, llega pronto...).
static func rival_card(index: int, state: String, action: Control) -> Control:
	var rival: RivalCompany = Rivals.company(index)
	var card: VBoxContainer = _card()
	var top: HBoxContainer = HBoxContainer.new()
	var name_label: Label = UiKit.left(_tr(rival.name_key), TEXT_SIZE + 2, _tint(rival.color))
	top.add_child(name_label)
	if action != null:
		top.add_child(action)
	card.add_child(top)
	var style: String = _tr("RIVAL_STYLE_" + rival.personality.id.to_upper())
	var founded: String = _tr("RIVAL_FOUNDED") % [rival.founded_year, style]
	card.add_child(UiKit.left(founded, SMALL_SIZE, HINT_COLOR))
	card.add_child(UiKit.left(state, SMALL_SIZE, Color.WHITE))
	if Rivals.taxi_count(index) > 0 or Hegemony.is_out(index):
		card.add_child(UiKit.left(_stats(index), SMALL_SIZE, Color.WHITE))
	var standing: RivalStanding = Hegemony.standing(index)
	if standing != null and not standing.is_out() and standing.days_without > 0:
		var days: int = int(Config.get_float("rival", "defeat_days"))
		var text: String = _tr("RIVAL_DANGER") % [standing.days_without, days]
		card.add_child(UiKit.left(text, SMALL_SIZE, DANGER_COLOR))
		card.add_child(ShareBar.new(CityRace.rival_danger(index), DANGER_COLOR))
	return card


static func _share_row(who: String, color: Color, share: float, trend: float) -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var name_label: Label = UiKit.left(who, SMALL_SIZE, color)
	name_label.custom_minimum_size.x = NAME_WIDTH
	name_label.size_flags_horizontal = Control.SIZE_FILL
	name_label.clip_text = true
	name_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	row.add_child(name_label)
	var bar: ShareBar = ShareBar.new(share, color)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(bar)
	var text: String = "%d%%" % roundi(share * 100.0)
	var trend_color: Color = Color.WHITE
	if trend > TREND_EPSILON:
		text += " ▲"
		trend_color = UP_COLOR
	elif trend < -TREND_EPSILON:
		text += " ▼"
		trend_color = DANGER_COLOR
	var share_label: Label = UiKit.left(text, SMALL_SIZE, trend_color)
	share_label.custom_minimum_size.x = SHARE_WIDTH
	share_label.size_flags_horizontal = Control.SIZE_FILL
	share_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(share_label)
	return row


## Barrios, negocios, carros y valor de la empresa index (-1 = jugador).
static func _stats(index: int) -> String:
	var owner_value: int = ZoneBoard.Owner.PLAYER if index < 0 else ZoneBoard.rival_owner(index)
	var value: String = BigNumber.from_float(CityRace.company_value(index)).to_short_string()
	return (
		_tr("COMPANY_STATS")
		% [
			Zones.board().count_of(owner_value),
			CityRace.shop_count(index),
			CityRace.car_count(index),
			value,
		]
	)


static func _card() -> VBoxContainer:
	var card: VBoxContainer = VBoxContainer.new()
	card.add_theme_constant_override("separation", 4)
	return card


static func _tint(color: Color) -> Color:
	return color.lerp(Color.WHITE, NAME_TINT)


static func _tr(key: String) -> String:
	return TranslationServer.translate(key)
