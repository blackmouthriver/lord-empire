class_name ProfilePanel
extends PanelContainer
## Perfil del personaje: nombre, nivel, título, vivienda, carro y apariencia, y el botón para
## volver a ver la historia (HU-09).

## Se pidió volver a ver el prólogo.
signal story_requested
## Se pidió abrir la pantalla de la familia (HU-41).
signal family_requested
## Se pidió abrir el garaje de colección (HU-45).
signal collection_requested
## Se pidieron los premios del día y los desafíos (antes, botón "Hoy" de la barra de arriba).
signal rewards_requested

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
	_add_button("FAMILY_OPEN", family_requested)
	_add_button("COLLECTION_OPEN", collection_requested)
	_add_button("NAV_REWARDS", rewards_requested)
	EventBus.xp_changed.connect(func(_level_value: int, _progress: float) -> void: _refresh())
	EventBus.player_named.connect(func(_player_name: String) -> void: _refresh())
	EventBus.avatar_changed.connect(func(_id: String) -> void: _refresh())
	_add_avatar_picker()


## Los botones de la familia y del garaje se arman en código, antes del de la historia.
func _add_button(key: String, pressed_signal: Signal) -> void:
	var story: Button = %ProfileStory
	var button: Button = Button.new()
	button.text = tr(key)
	button.custom_minimum_size = story.custom_minimum_size
	button.add_theme_font_size_override("font_size", story.get_theme_font_size("font_size"))
	button.pressed.connect(func() -> void: pressed_signal.emit())
	story.get_parent().add_child(button)
	story.get_parent().move_child(button, story.get_index())


## Fila con los avatares para cambiar (HU-81), debajo del personaje.
func _add_avatar_picker() -> void:
	var picker: AvatarPicker = AvatarPicker.new()
	picker.chosen.connect(func(id: String) -> void: Profile.set_avatar(id))
	_avatar.get_parent().add_child(picker)
	_avatar.get_parent().move_child(picker, _avatar.get_index() + 1)


## Abre el perfil con los datos actuales.
func open() -> void:
	_refresh()
	show()


func _refresh() -> void:
	_avatar.look = Progress.look()
	_avatar.avatar = Profile.avatar()
	_name.text = GameState.player_name
	_level.text = tr("PROFILE_LEVEL") % [GameState.level, Progress.stage_text("TITLE")]
	var home: HomeSpec = Housing.current_home()
	var home_name: String = tr(home.name_key) if home != null else Progress.stage_text("HOME")
	_home.text = tr("PROFILE_HOME") % home_name
	_car.text = tr("PROFILE_CAR") % Progress.stage_text("CAR")
	# Promedio de la calificación del servicio (HU-58).
	if GameState.service_count > 0:
		_car.text += "\n" + tr("PROFILE_SERVICE") % [Ratings.average(), GameState.service_count]
