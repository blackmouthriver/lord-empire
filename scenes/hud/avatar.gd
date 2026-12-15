class_name Avatar
extends Control
## Personaje de relleno dibujado con figuras. Tiene un traje por etapa (título):
## 0 taxista novato ... 5 Lord. El arte final lo hará jhonnatan.

enum Hat { CAP, NONE, FEDORA, TOP_HAT }

const SKIN_COLOR: Color = Color(0.85, 0.65, 0.5)
const HAIR_COLOR: Color = Color(0.2, 0.13, 0.08)
const GOLD_COLOR: Color = Color(0.95, 0.78, 0.2)
const NO_COLOR: Color = Color(0, 0, 0, 0)
## Un traje por etapa: camisa, saco (NO_COLOR = sin saco), corbata o cuello,
## pantalón y sombrero.
const OUTFITS: Array[Dictionary] = [
	{
		"shirt": Color(0.55, 0.55, 0.5),
		"jacket": NO_COLOR,
		"tie": NO_COLOR,
		"pants": Color(0.2, 0.25, 0.4),
		"hat": Hat.CAP,
		"hat_color": Color(0.8, 0.2, 0.2),
	},
	{
		"shirt": Color(0.95, 0.95, 0.97),
		"jacket": NO_COLOR,
		"tie": Color(0.3, 0.45, 0.75),
		"pants": Color(0.2, 0.25, 0.4),
		"hat": Hat.NONE,
		"hat_color": NO_COLOR,
	},
	{
		"shirt": Color(0.6, 0.8, 0.95),
		"jacket": Color(0.95, 0.75, 0.15),
		"tie": Color(0.15, 0.15, 0.2),
		"pants": Color(0.25, 0.25, 0.28),
		"hat": Hat.NONE,
		"hat_color": NO_COLOR,
	},
	{
		"shirt": Color(0.97, 0.97, 0.97),
		"jacket": Color(0.25, 0.3, 0.45),
		"tie": Color(0.75, 0.15, 0.2),
		"pants": Color(0.25, 0.3, 0.45),
		"hat": Hat.NONE,
		"hat_color": NO_COLOR,
	},
	{
		"shirt": Color(0.97, 0.97, 0.97),
		"jacket": Color(0.1, 0.1, 0.12),
		"tie": GOLD_COLOR,
		"pants": Color(0.1, 0.1, 0.12),
		"hat": Hat.FEDORA,
		"hat_color": Color(0.15, 0.15, 0.17),
	},
	{
		"shirt": Color(0.97, 0.97, 0.97),
		"jacket": Color(0.45, 0.08, 0.15),
		"tie": GOLD_COLOR,
		"pants": Color(0.1, 0.1, 0.12),
		"hat": Hat.TOP_HAT,
		"hat_color": Color(0.08, 0.08, 0.1),
	},
]
## Proporciones respecto a la altura del espacio del personaje.
const HEAD_RADIUS_RATIO: float = 0.14
const BODY_WIDTH_RATIO: float = 0.42
const BODY_HEIGHT_RATIO: float = 0.36
const LEGS_HEIGHT_RATIO: float = 0.22
const JACKET_OPENING_RATIO: float = 0.3

var look: int = 0:
	set(value):
		look = clampi(value, 0, OUTFITS.size() - 1)
		queue_redraw()


func _draw() -> void:
	var outfit: Dictionary = OUTFITS[look]
	var h: float = size.y
	var head_radius: float = h * HEAD_RADIUS_RATIO
	var head_center: Vector2 = Vector2(size.x / 2.0, head_radius * 1.4)
	var body_width: float = h * BODY_WIDTH_RATIO
	var body_top: float = head_center.y + head_radius
	var body: Rect2 = Rect2(
		(size.x - body_width) / 2.0, body_top, body_width, h * BODY_HEIGHT_RATIO
	)
	var legs: Rect2 = Rect2(body.position.x, body.end.y, body.size.x, h * LEGS_HEIGHT_RATIO)
	draw_rect(legs, outfit["pants"] as Color)
	_draw_torso(body, head_radius, outfit)
	draw_circle(head_center, head_radius, SKIN_COLOR)
	_draw_head_top(head_center, head_radius, outfit)


func _draw_torso(body: Rect2, head_radius: float, outfit: Dictionary) -> void:
	var jacket: Color = outfit["jacket"] as Color
	var shirt: Color = outfit["shirt"] as Color
	if jacket.a > 0.0:
		draw_rect(body, jacket)
		var opening: float = body.size.x * JACKET_OPENING_RATIO
		draw_rect(
			Rect2(body.get_center().x - opening / 2.0, body.position.y, opening, body.size.y), shirt
		)
	else:
		draw_rect(body, shirt)
	var tie: Color = outfit["tie"] as Color
	if tie.a <= 0.0:
		return
	var cx: float = body.get_center().x
	var tie_shape: PackedVector2Array = [
		Vector2(cx - head_radius * 0.2, body.position.y),
		Vector2(cx + head_radius * 0.2, body.position.y),
		Vector2(cx + head_radius * 0.25, body.position.y + body.size.y * 0.6),
		Vector2(cx, body.position.y + body.size.y * 0.75),
		Vector2(cx - head_radius * 0.25, body.position.y + body.size.y * 0.6),
	]
	draw_colored_polygon(tie_shape, tie)


func _draw_head_top(center: Vector2, radius: float, outfit: Dictionary) -> void:
	var color: Color = outfit["hat_color"] as Color
	match outfit["hat"] as Hat:
		Hat.CAP:
			draw_rect(
				Rect2(center - Vector2(radius, radius), Vector2(radius * 2.4, radius * 0.7)), color
			)
		Hat.FEDORA:
			draw_rect(
				Rect2(
					center.x - radius * 1.4, center.y - radius * 0.8, radius * 2.8, radius * 0.25
				),
				color
			)
			draw_rect(
				Rect2(
					center.x - radius * 0.8, center.y - radius * 1.5, radius * 1.6, radius * 0.75
				),
				color
			)
		Hat.TOP_HAT:
			draw_rect(
				Rect2(
					center.x - radius * 1.3, center.y - radius * 0.8, radius * 2.6, radius * 0.25
				),
				color
			)
			draw_rect(
				Rect2(
					center.x - radius * 0.75, center.y - radius * 2.2, radius * 1.5, radius * 1.45
				),
				color
			)
			draw_rect(
				Rect2(
					center.x - radius * 0.75, center.y - radius * 1.05, radius * 1.5, radius * 0.2
				),
				GOLD_COLOR
			)
		_:
			draw_arc(center, radius, PI, TAU, 16, HAIR_COLOR, radius * 0.5)
