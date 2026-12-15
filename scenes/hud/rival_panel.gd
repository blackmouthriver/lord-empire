class_name RivalPanel
extends PanelContainer
## Panel de los rivales (HU-23, HU-55): cada empresa rival con su estilo, sus taxis en la
## calle, sus viajes de hoy y sus barrios, y el marcador del día contra el rival que más
## lleva. Solo dibuja: los datos vienen de los gestores Rivals y Zones.

const ROW_FONT_SIZE: int = 26
## Cuánto se aclara el color de cada empresa para que se lea sobre el fondo.
const NAME_TINT: float = 0.45


func _ready() -> void:
	hide()
	%RivalTitle.text = tr("RIVALS_TITLE")
	%RivalInfo.text = tr("RIVALS_INFO")
	%ScoreTitle.text = tr("RIVAL_SCORE_TITLE")
	%RivalClose.text = tr("CLOSE")
	%RivalClose.pressed.connect(hide)
	EventBus.rival_score_changed.connect(func(_mine: int, _theirs: int) -> void: _refresh())
	EventBus.rival_taxis_changed.connect(func(_count: int) -> void: _refresh())
	EventBus.zone_owner_changed.connect(
		func(_district: int, _owner: int, _previous: int) -> void: _refresh()
	)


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
	for index: int in Rivals.companies().size():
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


## Fila de la empresa rival index.
func _company_row(index: int) -> Control:
	var rival: RivalCompany = Rivals.company(index)
	var label: Label = Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = %RivalInfo.custom_minimum_size.x
	label.add_theme_font_size_override("font_size", ROW_FONT_SIZE)
	label.add_theme_color_override("font_color", rival.color.lerp(Color.WHITE, NAME_TINT))
	var who: String = tr(rival.name_key)
	if Rivals.wanted_taxis(index) == 0 and Rivals.taxi_count(index) == 0:
		label.text = tr("RIVAL_COMPANY_SOON") % who
		return label
	var style: String = tr("RIVAL_STYLE_" + rival.personality.id.to_upper())
	var districts: int = Zones.board().count_of(ZoneBoard.rival_owner(index))
	label.text = (
		tr("RIVAL_COMPANY_ROW")
		% [who, style, Rivals.taxi_count(index), Rivals.rival_trips_today(index), districts]
	)
	return label
