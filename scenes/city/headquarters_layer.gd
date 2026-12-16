class_name HeadquartersLayer
extends Node2D
## Sede de la empresa en el mapa (HU-49): sale al contratar el primer conductor y crece con su
## nivel (garaje bajito, oficina, edificio y torre). Tocarla abre su panel. Arte de relleno.

## Alto del edificio en cada nivel de la sede; el ancho es fijo.
const HEIGHTS: Array[float] = [60.0, 85.0, 105.0, 125.0]
const WIDTH: float = 110.0
## Separación desde la calle hacia adentro de la manzana.
const STREET_GAP: float = 8.0
const BODY_COLOR: Color = Color(0.25, 0.55, 0.95)
const WINDOW_COLOR: Color = Color(0.85, 0.95, 1.0)
const DOOR_COLOR: Color = Color(0.15, 0.2, 0.3)
const OUTLINE_COLOR: Color = Color(0.1, 0.1, 0.12)
const WINDOW_SIZE: Vector2 = Vector2(16.0, 14.0)
const WINDOW_STEP: Vector2 = Vector2(26.0, 22.0)
const DOOR_SIZE: Vector2 = Vector2(40.0, 28.0)
const LABEL_FONT_SIZE: int = 24
const LABEL_OUTLINE: int = 6
## Letrero con el nombre de la empresa en la fachada (HU-76).
const SIGN_HEIGHT: float = 18.0
const SIGN_FONT_SIZE: int = 13
const SIGN_COLOR: Color = Color(1.0, 0.8, 0.1)


func _ready() -> void:
	EventBus.hq_upgraded.connect(func(_level: int) -> void: queue_redraw())
	EventBus.driver_hired.connect(func(_first: bool) -> void: queue_redraw())


## Rectángulo de la sede en su nivel actual, dentro de la manzana de abajo a la derecha de su
## esquina; apoyado en el borde de abajo de la manzana.
static func building_rect() -> Rect2:
	var layout: CityLayout = World.city_layout
	var node_id: int = Headquarters.node()
	var corner: Vector2 = layout.grid_to_world(World.city_graph.node_grid_position(node_id))
	var height: float = HEIGHTS[clampi(GameState.hq_level, 0, HEIGHTS.size() - 1)]
	var near: float = layout.street_width / 2.0 + STREET_GAP
	var bottom: float = layout.cell_size - near
	return Rect2(corner + Vector2(near, bottom - height), Vector2(WIDTH, height))


## true si world_position cae sobre la sede (solo cuando ya existe).
static func contains(world_position: Vector2) -> bool:
	return Headquarters.is_open() and building_rect().grow(STREET_GAP).has_point(world_position)


func _draw() -> void:
	if not Headquarters.is_open():
		return
	var rect: Rect2 = building_rect()
	draw_rect(rect, BODY_COLOR)
	draw_rect(rect, OUTLINE_COLOR, false, 3.0)
	var door: Vector2 = Vector2(rect.get_center().x - DOOR_SIZE.x / 2.0, rect.end.y - DOOR_SIZE.y)
	draw_rect(Rect2(door, DOOR_SIZE), DOOR_COLOR)
	var top: float = rect.position.y + SIGN_HEIGHT + WINDOW_STEP.y / 4.0
	var x: float = rect.position.x + (WIDTH - 3.0 * WINDOW_STEP.x) / 2.0 + WINDOW_STEP.x / 2.0
	var y: float = top
	while y + WINDOW_SIZE.y < door.y - 4.0:
		for column: int in 3:
			var at: Vector2 = Vector2(x + column * WINDOW_STEP.x - WINDOW_SIZE.x / 2.0, y)
			draw_rect(Rect2(at, WINDOW_SIZE), WINDOW_COLOR)
		y += WINDOW_STEP.y
	_draw_company_sign(rect)
	var font: Font = ThemeDB.fallback_font
	var text: String = tr(Headquarters.rules().name_key(GameState.hq_level))
	var label_at: Vector2 = Vector2(rect.position.x, rect.position.y - 8.0)
	var align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER
	draw_string_outline(
		font, label_at, text, align, WIDTH, LABEL_FONT_SIZE, LABEL_OUTLINE, OUTLINE_COLOR
	)
	draw_string(font, label_at, text, align, WIDTH, LABEL_FONT_SIZE)


func _draw_company_sign(rect: Rect2) -> void:
	var sign_rect: Rect2 = Rect2(rect.position, Vector2(rect.size.x, SIGN_HEIGHT))
	draw_rect(sign_rect, SIGN_COLOR)
	draw_rect(sign_rect, OUTLINE_COLOR, false, 2.0)
	var owner_name: String = GameState.player_name if not GameState.player_name.is_empty() else "?"
	var text: String = tr("HQ_SIGN") % owner_name
	var font: Font = ThemeDB.fallback_font
	var at: Vector2 = Vector2(rect.position.x, rect.position.y + SIGN_HEIGHT - 4.0)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, WIDTH, SIGN_FONT_SIZE, OUTLINE_COLOR)
