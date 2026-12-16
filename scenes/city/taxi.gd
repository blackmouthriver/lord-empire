class_name TaxiView
extends Node2D
## Taxi del jugador. Sigue al gestor Driving por el EventBus. Arte de relleno.

const BODY_SIZE: Vector2 = Vector2(30.0, 48.0)
const ROOF_SIZE: Vector2 = Vector2(22.0, 18.0)
const ROOF_COLOR: Color = Color(0.2, 0.2, 0.22)
const SIGN_SIZE: Vector2 = Vector2(12.0, 6.0)
const SIGN_COLOR: Color = Color(1.0, 1.0, 1.0)
const FRONT_SIZE: Vector2 = Vector2(26.0, 6.0)
const FRONT_COLOR: Color = Color(0.95, 0.95, 0.8)


func _ready() -> void:
	EventBus.taxi_moved.connect(_on_taxi_moved)
	position = Driving.taxi_position()
	# Pintura comprada con lingotes (HU-64).
	EventBus.paint_changed.connect(func(_id: String) -> void: queue_redraw())


func _on_taxi_moved(world_position: Vector2, heading: Vector2) -> void:
	position = world_position
	if heading != Vector2.ZERO:
		# El dibujo mira hacia arriba; se gira para mirar hacia donde avanza.
		rotation = heading.angle() + PI / 2.0


func _draw() -> void:
	draw_rect(Rect2(-BODY_SIZE / 2.0, BODY_SIZE), GoldShop.paint_color())
	draw_rect(Rect2(Vector2(-FRONT_SIZE.x / 2.0, -BODY_SIZE.y / 2.0), FRONT_SIZE), FRONT_COLOR)
	draw_rect(Rect2(-ROOF_SIZE / 2.0, ROOF_SIZE), ROOF_COLOR)
	draw_rect(Rect2(-SIGN_SIZE / 2.0, SIGN_SIZE), SIGN_COLOR)
