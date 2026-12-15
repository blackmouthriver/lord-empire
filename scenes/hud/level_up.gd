class_name LevelUpCelebration
extends Control
## Celebración al subir de nivel, al comprar el taxi propio o al contratar al primer conductor: texto grande que aparece
## con rebote y lluvia de papelitos.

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
	EventBus.driver_hired.connect(_on_driver_hired)
	EventBus.own_taxi_bought.connect(
		func() -> void: celebrate(tr("OWN_TAXI_TITLE"), tr("OWN_TAXI_SUBTITLE"))
	)


func _on_leveled_up(new_level: int, new_stage: bool) -> void:
	var subtitle: String = tr("NEW_TITLE") % Progress.stage_text("TITLE") if new_stage else ""
	celebrate(tr("LEVEL_UP") % new_level, subtitle)


func _on_driver_hired(first_time: bool) -> void:
	if first_time:
		celebrate(tr("FIRST_DRIVER_TITLE"), tr("FIRST_DRIVER_SUBTITLE"))


## Muestra la celebración con un título y un subtítulo (vacío = sin subtítulo).
func celebrate(title: String, subtitle: String) -> void:
	_title.text = title
	_subtitle.text = subtitle
	_subtitle.visible = not subtitle.is_empty()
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
