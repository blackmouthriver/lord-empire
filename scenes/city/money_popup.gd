class_name MoneyPopupLayer
extends Node2D
## Al cobrar un viaje (del jugador o del conductor), muestra "+$68" que sube y se desvanece sobre el taxi.

const RISE: Vector2 = Vector2(0.0, -90.0)
const DURATION_S: float = 1.2
const FONT_SIZE: int = 40
const OUTLINE_SIZE: int = 8
const TEXT_COLOR: Color = Color(0.45, 1.0, 0.5)
const OUTLINE_COLOR: Color = Color(0.05, 0.2, 0.05)
const START_OFFSET: Vector2 = Vector2(-60.0, -70.0)
const LABEL_WIDTH: float = 120.0


func _ready() -> void:
	EventBus.trip_paid.connect(_on_trip_paid)
	EventBus.driver_delivered.connect(_on_trip_paid)


func _on_trip_paid(amount: BigNumber, world_position: Vector2) -> void:
	var label: Label = Label.new()
	label.text = tr("MONEY_GAIN") % amount.to_short_string()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.custom_minimum_size = Vector2(LABEL_WIDTH, 0.0)
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	label.add_theme_color_override("font_color", TEXT_COLOR)
	label.add_theme_color_override("font_outline_color", OUTLINE_COLOR)
	label.add_theme_constant_override("outline_size", OUTLINE_SIZE)
	label.position = world_position + START_OFFSET
	add_child(label)
	var tween: Tween = create_tween().set_parallel(true)
	tween.tween_property(label, "position", label.position + RISE, DURATION_S)
	tween.tween_property(label, "modulate:a", 0.0, DURATION_S).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(label.queue_free)
