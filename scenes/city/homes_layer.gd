class_name HomesLayer
extends Node2D
## Viviendas en el mapa (HU-21): una casita en la manzana de cada vivienda. Donde vive va en
## dorado con una marca, las propias en azul y las demás en gris. Arte de relleno.

const HOUSE_SIZE: Vector2 = Vector2(64.0, 48.0)
const ROOF_HEIGHT: float = 30.0
## Separación desde la esquina hacia el centro de la manzana.
const CORNER_GAP: float = 14.0
const HOME_COLOR: Color = Color(1.0, 0.78, 0.2)
const OWNED_COLOR: Color = Color(0.45, 0.75, 1.0)
const OTHER_COLOR: Color = Color(0.82, 0.82, 0.86)
const ROOF_COLOR: Color = Color(0.45, 0.2, 0.18)
const DOOR_COLOR: Color = Color(0.3, 0.2, 0.15)
const DOOR_SIZE: Vector2 = Vector2(14.0, 22.0)
const MARK_RADIUS: float = 12.0
const MARK_COLOR: Color = Color(0.95, 0.25, 0.3)


func _ready() -> void:
	EventBus.home_changed.connect(func(_home_id: String) -> void: queue_redraw())
	EventBus.home_bought.connect(func(_home_id: String) -> void: queue_redraw())


func _draw() -> void:
	var footprint: Vector2 = HOUSE_SIZE + Vector2(0.0, ROOF_HEIGHT)
	for home: HomeSpec in Housing.catalog().homes():
		var spot: Rect2 = BuildingSpots.rect("home:" + home.id, home.node, footprint)
		var shadow: BatchCanvas = BatchCanvas.new()
		BuildingArt.draw_shadow(shadow, spot, ROOF_HEIGHT)
		shadow.flush(self)
		var top_left: Vector2 = spot.position + Vector2(0.0, ROOF_HEIGHT)
		_draw_house(top_left, _color_for(home))
		if home.id == GameState.home_id:
			var top: Vector2 = top_left + Vector2(HOUSE_SIZE.x / 2.0, -ROOF_HEIGHT)
			draw_circle(top, MARK_RADIUS, MARK_COLOR)


func _color_for(home: HomeSpec) -> Color:
	if home.id == GameState.home_id:
		return HOME_COLOR
	return OWNED_COLOR if Housing.is_owned(home.id) else OTHER_COLOR


func _draw_house(top_left: Vector2, color: Color) -> void:
	draw_rect(Rect2(top_left, HOUSE_SIZE), color)
	var roof: PackedVector2Array = [
		top_left,
		top_left + Vector2(HOUSE_SIZE.x, 0.0),
		top_left + Vector2(HOUSE_SIZE.x / 2.0, -ROOF_HEIGHT),
	]
	draw_colored_polygon(roof, ROOF_COLOR)
	var door: Vector2 = top_left + Vector2((HOUSE_SIZE.x - DOOR_SIZE.x) / 2.0, HOUSE_SIZE.y)
	draw_rect(Rect2(door - Vector2(0.0, DOOR_SIZE.y), DOOR_SIZE), DOOR_COLOR)
