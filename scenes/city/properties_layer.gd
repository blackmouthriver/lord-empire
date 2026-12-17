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
const EVENT_COLOR: Color = Color(1.0, 0.6, 0.2)
const EVENT_RADIUS: float = 12.0
## Parte del alto del edificio que es su piso; lo demás es la fachada que se ve.
const FOOTPRINT_RATIO: float = 0.45


func _ready() -> void:
	EventBus.rental_changed.connect(func(_id: String) -> void: queue_redraw())
	EventBus.rental_event.connect(func(_id: String, _event: int) -> void: queue_redraw())


## Rectángulo del edificio de la propiedad, en el lote libre más cercano a su esquina.
static func building_rect(info: RentalSpec) -> Rect2:
	return BuildingSpots.rect("rental:" + info.id, info.node, BUILDING_SIZE)


## Piso del edificio: la parte de abajo del rectángulo; el resto es su fachada (perspectiva).
static func _footprint(rect: Rect2) -> Rect2:
	var depth: float = rect.size.y * FOOTPRINT_RATIO
	return Rect2(rect.position.x, rect.end.y - depth, rect.size.x, depth)


static func _height(rect: Rect2) -> float:
	return rect.size.y * (1.0 - FOOTPRINT_RATIO) / BuildingArt.LIFT


## Propiedad cuyo edificio está en world_position; vacío si no hay ninguna.
static func property_at(world_position: Vector2) -> String:
	for info: RentalSpec in Rentals.specs():
		if building_rect(info).grow(CORNER_GAP).has_point(world_position):
			return info.id
	return ""


func _draw() -> void:
	var batch: BatchCanvas = BatchCanvas.new()
	for info: RentalSpec in Rentals.specs():
		var rect: Rect2 = building_rect(info)
		BuildingArt.draw_shadow(batch, _footprint(rect), _height(rect))
	for info: RentalSpec in Rentals.specs():
		var rect: Rect2 = building_rect(info)
		var property: RentalProperty = Rentals.owned(info.id)
		var color: Color = OWNED_COLOR if property != null else FOR_SALE_COLOR
		BuildingArt.draw_block(batch, _footprint(rect), _height(rect), color)
	batch.flush(self)
	for info: RentalSpec in Rentals.specs():
		var rect: Rect2 = building_rect(info)
		var property: RentalProperty = Rentals.owned(info.id)
		if property != null and property.event != RentalProperty.Event.NONE:
			draw_circle(rect.position + Vector2(rect.size.x, 0.0), EVENT_RADIUS, EVENT_COLOR)
