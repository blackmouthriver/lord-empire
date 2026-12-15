class_name LevelUpCelebration
extends Control
## Celebración al subir de nivel: texto grande que aparece con rebote y lluvia de papelitos.

const POP_SCALE: Vector2 = Vector2(1.3, 1.3)
const POP_S: float = 0.25
const HOLD_S: float = 1.6
const FADE_S: float = 0.5

@onready var _title: Label = %LevelUpTitle
@onready var _subtitle: Label = %LevelUpSubtitle
@onready var _confetti: CPUParticles2D = %Confetti


func _ready() -> void:
	hide()
	EventBus.leveled_up.connect(_on_leveled_up)


func _on_leveled_up(new_level: int, new_stage: bool) -> void:
	_title.text = tr("LEVEL_UP") % new_level
	_subtitle.text = tr("NEW_TITLE") % Progress.stage_text("TITLE") if new_stage else ""
	_subtitle.visible = new_stage
	modulate.a = 1.0
	pivot_offset = size / 2.0
	scale = Vector2.ONE
	show()
	_confetti.position = size / 2.0
	_confetti.restart()
	var tween: Tween = create_tween()
	tween.tween_property(self, "scale", POP_SCALE, POP_S).set_trans(Tween.TRANS_BACK)
	tween.tween_property(self, "scale", Vector2.ONE, POP_S)
	tween.tween_interval(HOLD_S)
	tween.tween_property(self, "modulate:a", 0.0, FADE_S)
	tween.tween_callback(hide)
