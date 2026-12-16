class_name PropertiesLayer
extends Node2D
## Propiedades para arrendar en el mapa (HU-40): un edificio alto en la manzana de cada una;
## las propias en verde y las demás en gris con candado. Tocar una abre su panel. Arte de
## relleno.

const BUILDING_SIZE: Vector2 = Vector2(56.0, 84.0)
## Separación desde la esquina hacia el centro de la manzana.
const CORNER_GAP: float = 14.0
const OWNED_COLOR: Color = Color(0.45, 0.85, 0.5)
const FOR_SALE_COLOR: Color = Color(0.7, 0.7, 0.76)
const WINDOW_COLOR: Color = Color(0.25, 0.3, 0.4)
const WINDOW_SIZE: Vector2 = Vector2(10.0, 10.0)
const WINDOW_GAP: float = 8.0
const EVENT_COLOR: Color = Color(1.0, 0.6, 0.2)
const EVENT_RADIUS: float = 12.0


func _ready() -> void:
	EventBus.rental_changed.connect(func(_id: String) -> void: queue_redraw())
	EventBus.rental_event.connect(func(_id: String, _event: int) -> void: queue_redraw())


## Rectángulo del edificio de la propiedad, en el lote libre más cercano a su esquina.
static func building_rect(info: RentalSpec) -> Rect2:
	return BuildingSpots.rect("rental:" + info.id, info.node, BUILDING_SIZE)


## Propiedad cuyo edificio está en world_position; vacío si no hay ninguna.
static func property_at(world_position: Vector2) -> String:
	for info: RentalSpec in Rentals.specs():
		if building_rect(info).grow(CORNER_GAP).has_point(world_position):
			return info.id
	return ""


func _draw() -> void:
	for info: RentalSpec in Rentals.specs():
		var rect: Rect2 = building_rect(info)
		var property: RentalProperty = Rentals.owned(info.id)
		draw_rect(rect, OWNED_COLOR if property != null else FOR_SALE_COLOR)
		_draw_windows(rect)
		if property != null and property.event != RentalProperty.Event.NONE:
			draw_circle(rect.position + Vector2(rect.size.x, 0.0), EVENT_RADIUS, EVENT_COLOR)


func _draw_windows(rect: Rect2) -> void:
	var y: float = rect.position.y + WINDOW_GAP
	while y + WINDOW_SIZE.y < rect.end.y - WINDOW_GAP:
		var x: float = rect.position.x + WINDOW_GAP
		while x + WINDOW_SIZE.x < rect.end.x - WINDOW_GAP / 2.0:
			draw_rect(Rect2(Vector2(x, y), WINDOW_SIZE), WINDOW_COLOR)
			x += WINDOW_SIZE.x + WINDOW_GAP
		y += WINDOW_SIZE.y + WINDOW_GAP
