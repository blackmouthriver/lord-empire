class_name ProfilePanel
extends PanelContainer
## Perfil del personaje: nombre, nivel, título, vivienda, carro y apariencia.

@onready var _avatar: Avatar = %Avatar
@onready var _name: Label = %ProfileName
@onready var _level: Label = %ProfileLevel
@onready var _home: Label = %ProfileHome
@onready var _car: Label = %ProfileCar


func _ready() -> void:
	hide()
	%ProfileClose.text = tr("CLOSE")
	%ProfileClose.pressed.connect(hide)
	EventBus.xp_changed.connect(func(_level_value: int, _progress: float) -> void: _refresh())
	EventBus.player_named.connect(func(_player_name: String) -> void: _refresh())


## Abre el perfil con los datos actuales.
func open() -> void:
	_refresh()
	show()


func _refresh() -> void:
	_avatar.look = Progress.look()
	_name.text = GameState.player_name
	_level.text = tr("PROFILE_LEVEL") % [GameState.level, Progress.stage_text("TITLE")]
	var home: HomeSpec = Housing.current_home()
	var home_name: String = tr(home.name_key) if home != null else Progress.stage_text("HOME")
	_home.text = tr("PROFILE_HOME") % home_name
	_car.text = tr("PROFILE_CAR") % Progress.stage_text("CAR")
