class_name ShopsLayer
extends Node2D
## Negocios en el mapa (HU-48): un edificio por negocio en una manzana de su barrio, incluida
## la panadería de Valeria. Los que no son del jugador van en gris con candado y su precio
## (o el nivel que piden); los propios, con su color y su nivel. Tocar uno abre su panel.
## Cada edificio lleva techo del color del dueño, fachada con toldo y letrero con su nombre
## (HU-76; texturas en `assets/art/buildings`).

const BAKERY_ID: String = "bakery"
const BUILDING_SIZE: Vector2 = Vector2(100.0, 80.0)
## Separación desde la calle hacia adentro de la manzana.
const STREET_GAP: float = 12.0
const LOCKED_COLOR: Color = Color(0.55, 0.55, 0.6)
const BURNED_COLOR: Color = Color(0.25, 0.22, 0.22)
const OUTLINE_COLOR: Color = Color(0.1, 0.1, 0.12)
const BAKERY_COLOR: Color = Color(1.0, 0.7, 0.45)
const SHOP_COLORS: Dictionary[String, Color] = {
	"fruit": Color(0.45, 0.85, 0.35),
	"flowers": Color(0.95, 0.5, 0.75),
	"tortillas": Color(0.95, 0.85, 0.4),
	"mechanic": Color(0.4, 0.55, 0.85),
	"gas": Color(0.95, 0.35, 0.3),
	"restaurant": Color(0.7, 0.45, 0.9),
	"radio": Color(0.95, 0.6, 0.2),
	"newsroom": Color(0.85, 0.85, 0.9),
	"logistics": Color(0.55, 0.4, 0.25),
	"tv": Color(0.3, 0.8, 0.85),
	"tech": Color(0.2, 0.9, 0.6),
}
const LOCK_SIZE: Vector2 = Vector2(18.0, 14.0)
const LOCK_LOOP: float = 7.0
## Dónde va el candado, en fracción del edificio.
const LOCK_SPOT: Vector2 = Vector2(0.5, 0.2)
const LOCK_COLOR: Color = Color(0.95, 0.85, 0.3)
const LABEL_FONT_SIZE: int = 26
const LABEL_OUTLINE: int = 6
## Letrero de la fachada, en fracción del edificio (debe coincidir con shop_front.svg).
const SIGN_RECT: Rect2 = Rect2(0.14, 0.35, 0.72, 0.225)
const SIGN_FONT_SIZE: int = 14
const SIGN_MIN_FONT_SIZE: int = 8
const SIGN_TEXT_COLOR: Color = Color(0.11, 0.12, 0.15)
const BAKERY_SIGN_KEY: String = "MAP_BAKERY"
## Alto que se usa para la sombra del edificio (BuildingArt).
const SHADOW_HEIGHT: float = 40.0


func _ready() -> void:
	EventBus.shops_view_toggled.connect(func(show_it: bool) -> void: visible = show_it)
	EventBus.shop_bought.connect(func(_id: String) -> void: queue_redraw())
	EventBus.shop_changed.connect(func(_id: String) -> void: queue_redraw())
	EventBus.leveled_up.connect(func(_level: int, _stage: bool) -> void: queue_redraw())
	EventBus.bakery_changed.connect(func(_state: int) -> void: queue_redraw())
	EventBus.rival_bought_shop.connect(func(_id: String, _company: int) -> void: queue_redraw())


## Esquina de cada edificio en el mapa: id del negocio -> nodo. Incluye la panadería.
static func corners() -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	result[BAKERY_ID] = int(Config.get_float("businesses", "bakery_node"))
	for spec: ShopSpec in Shops.catalog.shops():
		if spec.node != ShopSpec.NO_NODE:
			result[spec.id] = spec.node
	return result


## Rectángulo del edificio del negocio shop_id, en el lote libre más cercano a su esquina node_id.
static func building_rect(shop_id: String, node_id: int) -> Rect2:
	return BuildingSpots.rect("shop:" + shop_id, node_id, BUILDING_SIZE)


## Negocio cuyo edificio está en world_position; vacío si no hay ninguno.
static func shop_at(world_position: Vector2) -> String:
	var all: Dictionary[String, int] = corners()
	for shop_id: String in all:
		if building_rect(shop_id, all[shop_id]).grow(STREET_GAP).has_point(world_position):
			return shop_id
	return ""


func _draw() -> void:
	var all: Dictionary[String, int] = corners()
	var shadows: BatchCanvas = BatchCanvas.new()
	for shop_id: String in all:
		BuildingArt.draw_shadow(shadows, building_rect(shop_id, all[shop_id]), SHADOW_HEIGHT)
	shadows.flush(self)
	for shop_id: String in all:
		var rect: Rect2 = building_rect(shop_id, all[shop_id])
		if shop_id == BAKERY_ID:
			_draw_bakery(rect)
			_draw_sign(rect, tr(BAKERY_SIGN_KEY))
		else:
			var spec: ShopSpec = Shops.catalog.find(shop_id)
			_draw_shop(rect, spec)
			_draw_sign(rect, tr(spec.name_key))


func _draw_shop(rect: Rect2, spec: ShopSpec) -> void:
	var level: int = Shops.level(spec.id)
	if level > 0:
		_draw_building(rect, SHOP_COLORS.get(spec.id, LOCKED_COLOR))
		_draw_label(rect, tr("LEVEL_SHORT") % level, Color.WHITE)
		return
	# Negocio de un rival (HU-61): del color de su empresa, con el precio para quitárselo.
	var rival: RivalCompany = Rivals.company(RivalShops.owner_of(spec.id))
	if rival != null:
		_draw_building(rect, rival.color)
		var cost: String = BigNumber.from_float(RivalShops.takeover_cost(spec.id)).to_short_string()
		_draw_label(rect, "$" + cost, Color.WHITE)
		return
	_draw_building(rect, LOCKED_COLOR)
	_draw_lock(rect)
	if Shops.is_unlocked(spec.id):
		_draw_label(rect, "$" + BigNumber.from_float(spec.cost).to_short_string(), Color.WHITE)
	else:
		var needed: int = Config.get_int_array("career", "stage_levels")[spec.unlock_stage]
		_draw_label(rect, tr("LEVEL_SHORT") % needed, LOCKED_COLOR.lightened(0.3))


func _draw_bakery(rect: Rect2) -> void:
	match GameState.bakery_state:
		BakeryRules.State.OPEN:
			_draw_building(rect, BAKERY_COLOR)
		BakeryRules.State.BURNED:
			_draw_building(rect, BURNED_COLOR)
		_:
			_draw_building(rect, LOCKED_COLOR)
			_draw_lock(rect)


func _draw_building(rect: Rect2, color: Color) -> void:
	draw_texture_rect(StreetArt.texture("buildings/shop_roof"), rect, false, color)
	draw_texture_rect(StreetArt.texture("buildings/shop_front"), rect, false)


## Nombre del negocio en el letrero blanco de la fachada; achica la letra si no cabe.
func _draw_sign(rect: Rect2, text: String) -> void:
	var font: Font = ThemeDB.fallback_font
	var box: Rect2 = Rect2(
		rect.position + SIGN_RECT.position * rect.size, SIGN_RECT.size * rect.size
	)
	var size: int = SIGN_FONT_SIZE
	while (
		size > SIGN_MIN_FONT_SIZE and font.get_string_size(text, 0, -1, size).x > box.size.x - 4.0
	):
		size -= 1
	var baseline: float = box.get_center().y + font.get_ascent(size) / 2.0 - 1.0
	var at: Vector2 = Vector2(box.position.x, baseline)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, size, SIGN_TEXT_COLOR)


func _draw_lock(rect: Rect2) -> void:
	# En el techo, arriba del letrero, para no tapar el nombre.
	var center: Vector2 = rect.position + LOCK_SPOT * rect.size
	var body: Rect2 = Rect2(center - LOCK_SIZE / 2.0, LOCK_SIZE)
	draw_arc(center - Vector2(0.0, LOCK_SIZE.y / 2.0), LOCK_LOOP, PI, TAU, 12, LOCK_COLOR, 3.0)
	draw_rect(body, LOCK_COLOR)


func _draw_label(rect: Rect2, text: String, color: Color) -> void:
	var font: Font = ThemeDB.fallback_font
	var at: Vector2 = Vector2(rect.position.x, rect.end.y + LABEL_FONT_SIZE)
	var align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER
	draw_string_outline(
		font, at, text, align, rect.size.x, LABEL_FONT_SIZE, LABEL_OUTLINE, OUTLINE_COLOR
	)
	draw_string(font, at, text, align, rect.size.x, LABEL_FONT_SIZE, color)
