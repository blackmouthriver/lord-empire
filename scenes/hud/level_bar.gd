class_name LevelBar
extends PanelContainer
## Barra de nivel bajo la barra superior: nivel, progreso de experiencia, hora y clima (HU-24).
## Los botones de secciones están en la barra de navegación de abajo (NavBar).

## Colores de la barra de experiencia: fondo claro para que se vea sobre la barra oscura.
const XP_BACK_COLOR: Color = Color(0.28, 0.3, 0.36)
const XP_FILL_COLOR: Color = Color(1.0, 0.8, 0.25)

@onready var _level: Label = %LevelLabel
@onready var _bar: ProgressBar = %XpBar
@onready var _clock: Label = %ClockLabel


func _ready() -> void:
	add_theme_stylebox_override("panel", HudLayout.bar_style())
	HudLayout.style_label(_level)
	HudLayout.style_label(_clock)
	_bar.add_theme_stylebox_override("background", _bar_box(XP_BACK_COLOR))
	_bar.add_theme_stylebox_override("fill", _bar_box(XP_FILL_COLOR))
	EventBus.xp_changed.connect(_on_xp_changed)
	_on_xp_changed(GameState.level, Progress.progress_ratio())
	EventBus.game_hour_changed.connect(func(_hour: float) -> void: _update_clock())
	EventBus.weather_changed.connect(func(_rain: bool, _rush: bool) -> void: _update_clock())
	_update_clock()


func _on_xp_changed(level: int, progress: float) -> void:
	_level.text = tr("LEVEL_SHORT") % level
	_bar.value = progress


## Hora y, si hay, lluvia u hora pico.
func _update_clock() -> void:
	var state: WeatherState = Weather.state()
	var condition: String = ""
	if state != null and state.raining:
		condition = tr("WEATHER_RAIN")
	elif state != null and state.rush:
		condition = tr("WEATHER_RUSH")
	var time: String = Weather.clock_text()
	_clock.text = time if condition.is_empty() else tr("WEATHER_CLOCK") % [time, condition]


func _bar_box(color: Color) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(8)
	return box
