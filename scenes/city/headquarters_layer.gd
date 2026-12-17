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
## Sedes de las empresas rivales (HU-79): alto fijo, del color de su empresa.
const RIVAL_HEIGHT: float = 95.0
const RIVAL_SIGN_COLOR: Color = Color(0.95, 0.95, 0.95)
## Las vencidas se ven apagadas.
const OUT_TINT: Color = Color(0.45, 0.45, 0.48)
const LOGO_RADIUS: float = 16.0


func _ready() -> void:
	EventBus.hq_upgraded.connect(func(_level: int) -> void: queue_redraw())
	EventBus.driver_hired.connect(func(_first: bool) -> void: queue_redraw())
	EventBus.company_founded.connect(func(_name: String) -> void: queue_redraw())
	EventBus.rival_taxis_changed.connect(func(_count: int) -> void: queue_redraw())
	EventBus.rival_defeated.connect(func(_company: int) -> void: queue_redraw())
	EventBus.rival_bought.connect(func(_company: int, _cars: int) -> void: queue_redraw())


## Rectángulo de la sede en su nivel actual, en el lote libre más cercano a su esquina; crece
## hacia arriba desde el mismo piso.
static func building_rect() -> Rect2:
	var height: float = HEIGHTS[clampi(GameState.hq_level, 0, HEIGHTS.size() - 1)]
	var floor_y: float = HEIGHTS[0] / 2.0
	var center: Vector2 = BuildingSpots.center("hq", Headquarters.node())
	return Rect2(center.x - WIDTH / 2.0, center.y + floor_y - height, WIDTH, height)


## true si world_position cae sobre la sede (solo cuando ya existe).
static func contains(world_position: Vector2) -> bool:
	return Headquarters.is_open() and building_rect().grow(STREET_GAP).has_point(world_position)


func _draw() -> void:
	_draw_rival_headquarters()
	if not Headquarters.is_open():
		return
	var rect: Rect2 = building_rect()
	var shadow: BatchCanvas = BatchCanvas.new()
	BuildingArt.draw_shadow(shadow, rect, rect.size.y)
	shadow.flush(self)
	draw_rect(rect, BODY_COLOR)
	draw_rect(rect, OUTLINE_COLOR, false, 3.0)
	_draw_windows(rect)
	_draw_company_sign(rect)
	var font: Font = ThemeDB.fallback_font
	var text: String = tr(Headquarters.rules().name_key(GameState.hq_level))
	var label_at: Vector2 = Vector2(rect.position.x, rect.position.y - 8.0)
	var align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER
	draw_string_outline(
		font, label_at, text, align, WIDTH, LABEL_FONT_SIZE, LABEL_OUTLINE, OUTLINE_COLOR
	)
	draw_string(font, label_at, text, align, WIDTH, LABEL_FONT_SIZE)


## Puerta abajo y tres columnas de ventanas entre el letrero y la puerta.
func _draw_windows(rect: Rect2) -> void:
	var door: Vector2 = Vector2(rect.get_center().x - DOOR_SIZE.x / 2.0, rect.end.y - DOOR_SIZE.y)
	draw_rect(Rect2(door, DOOR_SIZE), DOOR_COLOR)
	var x: float = rect.position.x + (WIDTH - 3.0 * WINDOW_STEP.x) / 2.0 + WINDOW_STEP.x / 2.0
	var y: float = rect.position.y + SIGN_HEIGHT + WINDOW_STEP.y / 4.0
	while y + WINDOW_SIZE.y < door.y - 4.0:
		for column: int in 3:
			var at: Vector2 = Vector2(x + column * WINDOW_STEP.x - WINDOW_SIZE.x / 2.0, y)
			draw_rect(Rect2(at, WINDOW_SIZE), WINDOW_COLOR)
		y += WINDOW_STEP.y


func _draw_company_sign(rect: Rect2) -> void:
	var sign_rect: Rect2 = Rect2(rect.position, Vector2(rect.size.x, SIGN_HEIGHT))
	draw_rect(sign_rect, SIGN_COLOR)
	draw_rect(sign_rect, OUTLINE_COLOR, false, 2.0)
	var text: String = Founding.company_name()
	var font: Font = ThemeDB.fallback_font
	var at: Vector2 = Vector2(rect.position.x, rect.position.y + SIGN_HEIGHT - 4.0)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, WIDTH, SIGN_FONT_SIZE, OUTLINE_COLOR)
	if Founding.is_founded():
		var spec: Dictionary = Founding.logos()[Founding.logo()]
		var center: Vector2 = Vector2(rect.end.x, rect.position.y)
		CompanyLogo.draw_logo(
			self, center, LOGO_RADIUS, str(spec["shape"]), Color.html(str(spec["color"]))
		)


## Sede de cada empresa rival que ya llegó a la ciudad y no fue comprada (HU-79).
func _draw_rival_headquarters() -> void:
	for index: int in Rivals.companies().size():
		var rival: RivalCompany = Rivals.company(index)
		var standing: RivalStanding = Hegemony.standing(index)
		var arrived: bool = Rivals.wanted_taxis(index) > 0 or Rivals.taxi_count(index) > 0
		if not arrived or (standing != null and standing.bought):
			continue
		var out: bool = standing != null and standing.defeated
		var center: Vector2 = BuildingSpots.center("rival_" + rival.id, rival.base_node)
		var floor_y: float = center.y + HEIGHTS[0] / 2.0
		var rect: Rect2 = Rect2(center.x - WIDTH / 2.0, floor_y - RIVAL_HEIGHT, WIDTH, RIVAL_HEIGHT)
		var body: Color = OUT_TINT if out else rival.color
		var shadow: BatchCanvas = BatchCanvas.new()
		BuildingArt.draw_shadow(shadow, rect, rect.size.y)
		shadow.flush(self)
		draw_rect(rect, body)
		draw_rect(rect, OUTLINE_COLOR, false, 3.0)
		_draw_windows(rect)
		var sign_rect: Rect2 = Rect2(rect.position, Vector2(rect.size.x, SIGN_HEIGHT))
		draw_rect(sign_rect, RIVAL_SIGN_COLOR)
		draw_rect(sign_rect, OUTLINE_COLOR, false, 2.0)
		var at: Vector2 = Vector2(rect.position.x, rect.position.y + SIGN_HEIGHT - 4.0)
		var font: Font = ThemeDB.fallback_font
		draw_string(
			font,
			at,
			tr(rival.name_key),
			HORIZONTAL_ALIGNMENT_CENTER,
			WIDTH,
			SIGN_FONT_SIZE,
			OUTLINE_COLOR
		)
