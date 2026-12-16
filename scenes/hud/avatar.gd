class_name Avatar
extends Control
## Personaje dibujado con figuras (HU-81): cara, piel y pelo del avatar elegido, y la ropa de
## su etapa (título). En la primera etapa usa la ropa del avatar (chaqueta de mezclilla, chaqueta
## rosa…); después, el traje de cada etapa hasta Lord. El arte final lo puede hacer jhonnatan.

enum Hat { NONE, FEDORA, TOP_HAT }

const GOLD_COLOR: Color = Color(0.95, 0.78, 0.2)
const NO_COLOR: Color = Color(0, 0, 0, 0)
const OUTLINE: Color = Color(0.12, 0.1, 0.1)
const EYE_COLOR: Color = Color(0.16, 0.1, 0.08)
const MOUTH_COLOR: Color = Color(0.55, 0.18, 0.15)
const CAP_COLOR: Color = Color(0.2, 0.21, 0.24)
const SHOES_COLOR: Color = Color(0.8, 0.18, 0.16)
## Trajes de las etapas 2 a 6 (la 1 es la ropa del avatar): camisa, saco, corbata, pantalón y
## sombrero.
const OUTFITS: Array[Dictionary] = [
	{
		"shirt": Color(0.95, 0.95, 0.97),
		"jacket": NO_COLOR,
		"tie": Color(0.3, 0.45, 0.75),
		"pants": Color(0.2, 0.25, 0.4),
		"hat": Hat.NONE,
	},
	{
		"shirt": Color(0.6, 0.8, 0.95),
		"jacket": Color(0.95, 0.75, 0.15),
		"tie": Color(0.15, 0.15, 0.2),
		"pants": Color(0.25, 0.25, 0.28),
		"hat": Hat.NONE,
	},
	{
		"shirt": Color(0.97, 0.97, 0.97),
		"jacket": Color(0.25, 0.3, 0.45),
		"tie": Color(0.75, 0.15, 0.2),
		"pants": Color(0.25, 0.3, 0.45),
		"hat": Hat.NONE,
	},
	{
		"shirt": Color(0.97, 0.97, 0.97),
		"jacket": Color(0.1, 0.1, 0.12),
		"tie": GOLD_COLOR,
		"pants": Color(0.1, 0.1, 0.12),
		"hat": Hat.FEDORA,
	},
	{
		"shirt": Color(0.97, 0.97, 0.97),
		"jacket": Color(0.45, 0.08, 0.15),
		"tie": GOLD_COLOR,
		"pants": Color(0.1, 0.1, 0.12),
		"hat": Hat.TOP_HAT,
	},
]
## Proporciones respecto a la altura del espacio del personaje.
const HEAD_RADIUS_RATIO: float = 0.13
const BODY_WIDTH_RATIO: float = 0.4
const BODY_HEIGHT_RATIO: float = 0.34
const LEGS_HEIGHT_RATIO: float = 0.24
const JACKET_OPENING_RATIO: float = 0.32

## Etapa del jugador (0 a 5): elige la ropa.
var look: int = 0:
	set(value):
		look = clampi(value, 0, OUTFITS.size())
		queue_redraw()
## Avatar elegido (cara, pelo y ropa de la primera etapa); null = colores por defecto.
var avatar: AvatarCatalog.Look = null:
	set(value):
		avatar = value
		queue_redraw()


func _draw() -> void:
	var person: AvatarCatalog.Look = avatar if avatar != null else AvatarCatalog.Look.new()
	var outfit: Dictionary = _outfit(person)
	var h: float = size.y
	var head_radius: float = h * HEAD_RADIUS_RATIO
	var head: Vector2 = Vector2(size.x / 2.0, head_radius * 1.6)
	var width: float = h * BODY_WIDTH_RATIO * (0.9 if person.female else 1.0)
	var body: Rect2 = Rect2(
		(size.x - width) / 2.0, head.y + head_radius * 0.9, width, h * BODY_HEIGHT_RATIO
	)
	var legs: Rect2 = Rect2(
		body.position.x + width * 0.08, body.end.y, width * 0.84, h * LEGS_HEIGHT_RATIO
	)
	if person.hair_style == "long" or person.hair_style == "ponytail":
		_draw_back_hair(head, head_radius, person)
	draw_rect(legs, outfit["pants"] as Color)
	draw_line(
		legs.get_center() - Vector2(0, legs.size.y / 2),
		Vector2(legs.get_center().x, legs.end.y),
		OUTLINE,
		2.0
	)
	var shoe: Vector2 = Vector2(legs.size.x / 2.0 + 4.0, h * 0.04)
	draw_rect(Rect2(Vector2(legs.position.x - 2.0, legs.end.y), shoe), SHOES_COLOR)
	draw_rect(Rect2(Vector2(legs.get_center().x, legs.end.y), shoe), SHOES_COLOR)
	_draw_torso(body, head_radius, outfit)
	draw_rect(
		Rect2(
			head.x - head_radius * 0.35,
			head.y + head_radius * 0.6,
			head_radius * 0.7,
			head_radius * 0.5
		),
		person.skin
	)
	draw_circle(head, head_radius, person.skin)
	_draw_face(head, head_radius)
	_draw_hair(head, head_radius, person)
	_draw_hat(head, head_radius, outfit["hat"] as Hat)


func _outfit(person: AvatarCatalog.Look) -> Dictionary:
	if look > 0:
		return OUTFITS[look - 1]
	return {
		"shirt": person.shirt,
		"jacket": person.jacket,
		"tie": NO_COLOR,
		"pants": person.pants,
		"hat": Hat.NONE,
	}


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
	draw_rect(body, OUTLINE, false, 2.0)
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


func _draw_face(center: Vector2, radius: float) -> void:
	var eye_y: float = center.y + radius * 0.05
	for side: float in [-1.0, 1.0]:
		var eye: Vector2 = Vector2(center.x + side * radius * 0.38, eye_y)
		draw_circle(eye, radius * 0.16, Color.WHITE)
		draw_circle(eye, radius * 0.1, EYE_COLOR)
		var brow: Vector2 = eye - Vector2(0.0, radius * 0.3)
		draw_line(
			brow - Vector2(radius * 0.18, 0.0),
			brow + Vector2(radius * 0.18, -side * 0.0),
			EYE_COLOR,
			2.0
		)
	draw_arc(
		center + Vector2(0.0, radius * 0.4),
		radius * 0.32,
		0.15 * PI,
		0.85 * PI,
		10,
		MOUTH_COLOR,
		3.0
	)


func _draw_back_hair(center: Vector2, radius: float, person: AvatarCatalog.Look) -> void:
	if person.hair_style == "long":
		draw_rect(
			Rect2(center.x - radius * 1.1, center.y - radius * 0.2, radius * 2.2, radius * 2.0),
			person.hair
		)
	else:
		var tail: PackedVector2Array = [
			center + Vector2(radius * 0.6, -radius * 0.9),
			center + Vector2(radius * 1.6, -radius * 0.2),
			center + Vector2(radius * 1.4, radius * 1.6),
			center + Vector2(radius * 0.9, radius * 0.3),
		]
		draw_colored_polygon(tail, person.hair)


func _draw_hair(center: Vector2, radius: float, person: AvatarCatalog.Look) -> void:
	var hair: Color = person.hair
	match person.hair_style:
		"cap":
			draw_arc(center, radius, PI, TAU, 16, hair, radius * 0.35)
			if look == 0:
				_draw_cap(center, radius)
		"curly":
			for step: int in 7:
				var angle: float = PI + PI * step / 6.0
				draw_circle(
					center + Vector2(cos(angle), sin(angle)) * radius * 0.9, radius * 0.32, hair
				)
		"bun":
			draw_arc(center, radius * 0.95, PI, TAU, 16, hair, radius * 0.45)
			draw_circle(center - Vector2(0.0, radius * 1.15), radius * 0.45, hair)
		_:
			draw_arc(center, radius * 0.95, PI * 0.95, TAU * 1.0, 16, hair, radius * 0.45)


## Gorra al revés: cúpula sobre la frente y visera hacia atrás, sin tapar la cara.
func _draw_cap(center: Vector2, radius: float) -> void:
	var dome: PackedVector2Array = []
	var top: Vector2 = center - Vector2(0.0, radius * 0.3)
	for step: int in 13:
		var angle: float = PI + PI * step / 12.0
		dome.append(top + Vector2(cos(angle) * radius * 1.02, sin(angle) * radius * 0.85))
	draw_colored_polygon(dome, CAP_COLOR)
	draw_rect(
		Rect2(top.x - radius * 1.02, top.y - radius * 0.08, radius * 2.04, radius * 0.16), CAP_COLOR
	)
	draw_rect(
		Rect2(top.x + radius * 0.6, top.y - radius * 0.2, radius * 0.7, radius * 0.22), CAP_COLOR
	)


func _draw_hat(center: Vector2, radius: float, hat: Hat) -> void:
	var color: Color = Color(0.1, 0.1, 0.12)
	match hat:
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
