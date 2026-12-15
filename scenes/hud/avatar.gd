class_name Avatar
extends Control
## Personaje de relleno dibujado con figuras: apariencia 0 (camiseta gastada y gorra)
## o 1 (camisa limpia). El arte final lo hará jhonnatan.

const SKIN_COLOR: Color = Color(0.85, 0.65, 0.5)
const HAIR_COLOR: Color = Color(0.2, 0.13, 0.08)
const PANTS_COLOR: Color = Color(0.2, 0.25, 0.4)
const LOOK_SHIRT_COLORS: Array[Color] = [Color(0.55, 0.55, 0.5), Color(0.95, 0.95, 0.97)]
const CAP_COLOR: Color = Color(0.8, 0.2, 0.2)
const COLLAR_COLOR: Color = Color(0.3, 0.45, 0.75)
## Proporciones respecto a la altura del espacio del personaje.
const HEAD_RADIUS_RATIO: float = 0.14
const BODY_WIDTH_RATIO: float = 0.42
const BODY_HEIGHT_RATIO: float = 0.36
const LEGS_HEIGHT_RATIO: float = 0.22

var look: int = 0:
	set(value):
		look = value
		queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	var head_radius: float = h * HEAD_RADIUS_RATIO
	var head_center: Vector2 = Vector2(w / 2.0, head_radius * 1.4)
	var body_top: float = head_center.y + head_radius
	var body_width: float = h * BODY_WIDTH_RATIO
	var body: Rect2 = Rect2((w - body_width) / 2.0, body_top, body_width, h * BODY_HEIGHT_RATIO)
	var legs: Rect2 = Rect2(body.position.x, body.end.y, body.size.x, h * LEGS_HEIGHT_RATIO)
	draw_rect(legs, PANTS_COLOR)
	draw_rect(body, LOOK_SHIRT_COLORS[clampi(look, 0, LOOK_SHIRT_COLORS.size() - 1)])
	draw_circle(head_center, head_radius, SKIN_COLOR)
	if look == 0:
		var cap: Rect2 = Rect2(
			head_center - Vector2(head_radius, head_radius),
			Vector2(head_radius * 2.4, head_radius * 0.7)
		)
		draw_rect(cap, CAP_COLOR)
	else:
		draw_arc(head_center, head_radius, PI, TAU, 16, HAIR_COLOR, head_radius * 0.5)
		var collar: PackedVector2Array = [
			Vector2(w / 2.0 - head_radius * 0.6, body_top),
			Vector2(w / 2.0, body_top + head_radius * 0.8),
			Vector2(w / 2.0 + head_radius * 0.6, body_top),
		]
		draw_colored_polygon(collar, COLLAR_COLOR)
