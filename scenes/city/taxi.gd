class_name TaxiView
extends Node2D
## Taxi del jugador. Por ahora arte de relleno dibujado con figuras simples.

const BODY_SIZE: Vector2 = Vector2(30.0, 48.0)
const BODY_COLOR: Color = Color(1.0, 0.8, 0.1)
const ROOF_SIZE: Vector2 = Vector2(22.0, 18.0)
const ROOF_COLOR: Color = Color(0.2, 0.2, 0.22)
const SIGN_SIZE: Vector2 = Vector2(12.0, 6.0)
const SIGN_COLOR: Color = Color(1.0, 1.0, 1.0)


## Coloca el taxi en una intersección del barrio.
func place_at_node(node_id: int) -> void:
	var cell: Vector2i = World.city_graph.node_grid_position(node_id)
	position = World.city_layout.grid_to_world(cell)


func _draw() -> void:
	draw_rect(Rect2(-BODY_SIZE / 2.0, BODY_SIZE), BODY_COLOR)
	draw_rect(Rect2(-ROOF_SIZE / 2.0, ROOF_SIZE), ROOF_COLOR)
	draw_rect(Rect2(-SIGN_SIZE / 2.0, SIGN_SIZE), SIGN_COLOR)
