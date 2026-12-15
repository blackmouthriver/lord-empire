class_name RivalPanel
extends PanelContainer
## Panel del rival (HU-23): quién es Grupo Salgado, cuántos taxis tiene en la calle y el
## marcador de viajes del día. Solo dibuja: los datos vienen del gestor Rivals.


func _ready() -> void:
	hide()
	%RivalTitle.text = tr(Config.get_section("rival").get("company_key", "RIVAL_SALGADO"))
	%ScoreTitle.text = tr("RIVAL_SCORE_TITLE")
	%RivalClose.text = tr("CLOSE")
	%RivalClose.pressed.connect(hide)
	EventBus.rival_score_changed.connect(func(_mine: int, _theirs: int) -> void: _refresh())
	EventBus.rival_taxis_changed.connect(func(_count: int) -> void: _refresh())


## Abre el panel con los datos al día.
func open() -> void:
	show()
	_refresh()


func _refresh() -> void:
	if not visible:
		return
	var personality: RivalPersonality = Rivals.personality()
	var style: String = (
		"" if personality == null else tr("RIVAL_STYLE_" + personality.id.to_upper())
	)
	%RivalInfo.text = tr("RIVAL_INFO") % [style, Rivals.taxi_count()]
	%PlayerScore.text = tr("RIVAL_SCORE_PLAYER") % Rivals.player_trips_today()
	%RivalScore.text = tr("RIVAL_SCORE_RIVAL") % Rivals.rival_trips_today()
	var leader: RivalScore.Leader = Rivals.leader()
	%LeaderLabel.text = tr("RIVAL_LEADER_%s" % RivalScore.Leader.keys()[leader])
