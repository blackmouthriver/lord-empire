class_name RivalPanel
extends PanelContainer
## Panel de los rivales (HU-23, HU-55): cada empresa rival con su estilo, sus taxis en la
## calle, sus viajes de hoy y sus barrios, y el marcador del día contra el rival que más
## lleva. Las vencidas se pueden comprar (HU-56). Solo dibuja y envía comandos: los datos
## vienen de los gestores Rivals, Zones y Hegemony.

const ROW_FONT_SIZE: int = 26
const BUY_BUTTON_SIZE: Vector2 = Vector2(200, 72)
## Color del aviso de trampa (HU-42).
const TRICK_COLOR: Color = Color(1.0, 0.6, 0.4)

## Vuelve a armar el panel sin perder un toque (ver RefreshGate).
var _gate: RefreshGate


func _ready() -> void:
	_gate = RefreshGate.attach(self, _refresh)
	hide()
	%RivalTitle.text = tr("RIVALS_TITLE")
	var defeat_days: int = int(Config.get_float("rival", "defeat_days"))
	%RivalInfo.text = tr("RIVALS_INFO") + " " + tr("RIVAL_DEFEAT_HINT") % defeat_days
	var dominance: int = roundi(Config.get_float("city_race", "dominance_share") * 100.0)
	var days: int = int(Config.get_float("city_race", "defeat_days"))
	%RivalInfo.text += " " + tr("PLAYER_DEFEAT_HINT") % [dominance, days]
	%ScoreTitle.text = tr("RIVAL_SCORE_TITLE")
	%RivalClose.text = tr("CLOSE")
	%RivalClose.pressed.connect(hide)
	EventBus.rival_score_changed.connect(func(_mine: int, _theirs: int) -> void: _gate.request())
	EventBus.rival_taxis_changed.connect(func(_count: int) -> void: _gate.request())
	EventBus.zone_owner_changed.connect(
		func(_district: int, _owner: int, _previous: int) -> void: _gate.request()
	)
	EventBus.rival_defeated.connect(func(_company: int) -> void: _gate.request())
	EventBus.money_changed.connect(func(_total: BigNumber) -> void: _gate.request())
	EventBus.trick_rumor.connect(func(_kind: int) -> void: _gate.request())
	EventBus.trick_landed.connect(func(_kind: int, _defended: bool) -> void: _gate.request())
	EventBus.city_shares_changed.connect(_gate.request)
	EventBus.rival_bought_shop.connect(func(_id: String, _company: int) -> void: _gate.request())
	EventBus.company_founded.connect(func(_name: String) -> void: _gate.request())


## Abre el panel con los datos al día.
func open() -> void:
	show()
	_refresh()


func _refresh() -> void:
	if not visible:
		return
	var list: VBoxContainer = %CompanyList
	for child: Node in list.get_children():
		child.queue_free()
	list.add_child(CompanyCards.hegemony_board())
	list.add_child(HSeparator.new())
	if Tricks.pending() != null:
		list.add_child(_trick_row(Tricks.pending()))
	list.add_child(CompanyCards.player_card())
	for index: int in Rivals.companies().size():
		list.add_child(HSeparator.new())
		list.add_child(_company_row(index))
	%PlayerScore.text = tr("RIVAL_SCORE_PLAYER") % Rivals.player_trips_today()
	var top: RivalCompany = Rivals.company(Rivals.top_company())
	var top_name: String = "" if top == null else tr(top.name_key)
	%RivalScore.text = tr("RIVAL_SCORE_RIVAL") % [top_name, Rivals.rival_trips_today()]
	var leader: RivalScore.Leader = Rivals.leader()
	var leader_text: String = tr("RIVAL_LEADER_%s" % RivalScore.Leader.keys()[leader])
	if leader == RivalScore.Leader.RIVAL:
		leader_text = leader_text % top_name
	%LeaderLabel.text = leader_text


## Ficha de la empresa rival index (HU-79) con su estado y, si está vencida y vende, "Comprar".
func _company_row(index: int) -> Control:
	var rival: RivalCompany = Rivals.company(index)
	var standing: RivalStanding = Hegemony.standing(index)
	var action: Control = null
	if standing != null and standing.defeated and not standing.bought:
		action = _buy_button(index, rival)
	return CompanyCards.rival_card(index, _company_text(index), action)


func _company_text(index: int) -> String:
	var standing: RivalStanding = Hegemony.standing(index)
	if standing != null and standing.bought:
		return tr("RIVAL_STATE_BOUGHT")
	if standing != null and standing.defeated:
		return tr("RIVAL_STATE_DEFEATED")
	if Rivals.wanted_taxis(index) == 0 and Rivals.taxi_count(index) == 0:
		return tr("RIVAL_STATE_SOON")
	return tr("RIVAL_STATE_ACTIVE") % Rivals.rival_trips_today(index)


func _buy_button(index: int, rival: RivalCompany) -> Button:
	var button: Button = Button.new()
	button.custom_minimum_size = BUY_BUTTON_SIZE
	button.add_theme_font_size_override("font_size", ROW_FONT_SIZE)
	if not rival.buyable:
		button.text = tr("RIVAL_NOT_FOR_SALE")
		button.disabled = true
		return button
	button.text = tr("RIVAL_BUY") % Hegemony.buy_cost(index).to_short_string()
	button.disabled = not Hegemony.can_buy(index)
	button.pressed.connect(
		func() -> void:
			Hegemony.buy(index)
			_refresh()
	)
	return button


## Fila de la trampa que viene (HU-42): el rumor y el botón para defenderse a tiempo.
func _trick_row(trick: RivalTrick) -> Control:
	var row: VBoxContainer = VBoxContainer.new()
	var kind: String = RivalTrick.Kind.keys()[trick.kind]
	var label: Label = Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", ROW_FONT_SIZE)
	label.add_theme_color_override("font_color", TRICK_COLOR)
	label.text = tr("TRICK_RUMOR_" + kind) % trick.days_left
	if trick.kind == RivalTrick.Kind.LAWSUIT and Shops.catalog.find(trick.target) != null:
		label.text += " (" + tr(Shops.catalog.find(trick.target).name_key) + ")"
	row.add_child(label)
	var button: Button = Button.new()
	button.custom_minimum_size = Vector2(0.0, BUY_BUTTON_SIZE.y)
	button.add_theme_font_size_override("font_size", ROW_FONT_SIZE)
	if trick.defended:
		button.text = tr("TRICK_DEFENDED")
		button.disabled = true
	else:
		var cost: String = BigNumber.from_float(Tricks.defense_cost()).to_short_string()
		button.text = tr("TRICK_DEFEND_" + kind) % cost
		button.disabled = not Tricks.can_defend()
		button.pressed.connect(
			func() -> void:
				Tricks.defend()
				_refresh()
		)
	row.add_child(button)
	return row
