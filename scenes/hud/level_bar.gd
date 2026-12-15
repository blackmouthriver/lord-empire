class_name LevelBar
extends PanelContainer
## Barra de nivel bajo la barra superior: nivel, progreso de experiencia y botón de perfil.

signal profile_requested

@onready var _level: Label = %LevelLabel
@onready var _bar: ProgressBar = %XpBar


func _ready() -> void:
	%ProfileButton.text = tr("PROFILE")
	%ProfileButton.pressed.connect(func() -> void: profile_requested.emit())
	EventBus.xp_changed.connect(_on_xp_changed)
	_on_xp_changed(GameState.level, Progress.progress_ratio())


func _on_xp_changed(level: int, progress: float) -> void:
	_level.text = tr("LEVEL_SHORT") % level
	_bar.value = progress
