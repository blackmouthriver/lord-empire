class_name LevelBar
extends PanelContainer
## Barra de nivel bajo la barra superior: nivel, progreso de experiencia, hora y clima (HU-24)
## y botones de taxi,
## flotilla, vivienda, rival, perfil y ajustes.

signal taxi_requested
signal profile_requested
signal fleet_requested
signal home_requested
signal rival_requested
signal settings_requested

@onready var _level: Label = %LevelLabel
@onready var _bar: ProgressBar = %XpBar
@onready var _clock: Label = %ClockLabel


func _ready() -> void:
	%TaxiButton.text = tr("TAXI")
	%TaxiButton.pressed.connect(func() -> void: taxi_requested.emit())
	%ProfileButton.text = tr("PROFILE")
	%ProfileButton.pressed.connect(func() -> void: profile_requested.emit())
	%FleetButton.text = tr("FLEET")
	%FleetButton.pressed.connect(func() -> void: fleet_requested.emit())
	%HomeButton.text = tr("HOME")
	%HomeButton.pressed.connect(func() -> void: home_requested.emit())
	%RivalButton.text = tr("RIVAL")
	%RivalButton.pressed.connect(func() -> void: rival_requested.emit())
	%SettingsButton.text = tr("SETTINGS")
	%SettingsButton.pressed.connect(func() -> void: settings_requested.emit())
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
