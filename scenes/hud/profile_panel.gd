class_name ProfilePanel
extends PanelContainer
## Perfil del personaje: nombre, nivel, título, vivienda, carro y apariencia, y el botón para
## volver a ver la historia (HU-09).

## Se pidió volver a ver el prólogo.
signal story_requested
## Se pidió abrir la pantalla de la familia (HU-41).
signal family_requested

@onready var _avatar: Avatar = %Avatar
@onready var _name: Label = %ProfileName
@onready var _level: Label = %ProfileLevel
@onready var _home: Label = %ProfileHome
@onready var _car: Label = %ProfileCar


func _ready() -> void:
	hide()
	%ProfileClose.text = tr("CLOSE")
	%ProfileClose.pressed.connect(hide)
	%ProfileStory.text = tr("PROFILE_STORY")
	%ProfileStory.pressed.connect(func() -> void: story_requested.emit())
	_add_family_button()
	EventBus.xp_changed.connect(func(_level_value: int, _progress: float) -> void: _refresh())
	EventBus.player_named.connect(func(_player_name: String) -> void: _refresh())


## El botón de la familia se arma en código, justo antes del de la historia.
func _add_family_button() -> void:
	var story: Button = %ProfileStory
	var family: Button = Button.new()
	family.text = tr("FAMILY_OPEN")
	family.custom_minimum_size = story.custom_minimum_size
	family.add_theme_font_size_override("font_size", story.get_theme_font_size("font_size"))
	family.pressed.connect(func() -> void: family_requested.emit())
	story.get_parent().add_child(family)
	story.get_parent().move_child(family, story.get_index())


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
