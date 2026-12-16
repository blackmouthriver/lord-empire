class_name ShareBar
extends Control
## Barra horizontal simple (HU-77, HU-78): parte de la ciudad de una empresa o su peligro.

const BACK_COLOR: Color = Color(1.0, 1.0, 1.0, 0.12)
const HEIGHT: float = 16.0

## Llenado de 0 a 1.
var fill: float = 0.0:
	set(value):
		fill = clampf(value, 0.0, 1.0)
		queue_redraw()
var color: Color = Color.WHITE:
	set(value):
		color = value
		queue_redraw()


func _init(p_fill: float = 0.0, p_color: Color = Color.WHITE) -> void:
	fill = p_fill
	color = p_color
	custom_minimum_size = Vector2(0.0, HEIGHT)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACK_COLOR)
	if fill > 0.0:
		draw_rect(Rect2(Vector2.ZERO, Vector2(size.x * fill, size.y)), color)
