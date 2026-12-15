class_name RouteLine
extends Line2D
## Dibuja en el mapa la ruta que sigue el taxi.

const ROUTE_WIDTH: float = 14.0
const ROUTE_COLOR: Color = Color(0.2, 0.75, 1.0, 0.8)


func _ready() -> void:
	width = ROUTE_WIDTH
	default_color = ROUTE_COLOR
	joint_mode = Line2D.LINE_JOINT_ROUND
	begin_cap_mode = Line2D.LINE_CAP_ROUND
	end_cap_mode = Line2D.LINE_CAP_ROUND
	EventBus.taxi_route_changed.connect(_on_route_changed)


func _on_route_changed(new_points: PackedVector2Array) -> void:
	points = new_points
