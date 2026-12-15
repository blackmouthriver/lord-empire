class_name ShopsLayer
extends Node2D
## Negocios en el mapa (HU-48): un edificio por negocio en una manzana de su barrio, incluida
## la panadería de Valeria. Los que no son del jugador van en gris con candado y su precio
## (o el nivel que piden); los propios, con su color y su nivel. Tocar uno abre su panel.
## Arte de relleno.

const BAKERY_ID: String = "bakery"
const BUILDING_SIZE: Vector2 = Vector2(100.0, 80.0)
## Separación desde la calle hacia adentro de la manzana.
const STREET_GAP: float = 12.0
const AWNING_HEIGHT: float = 14.0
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
const LOCK_COLOR: Color = Color(0.95, 0.85, 0.3)
const LABEL_FONT_SIZE: int = 26
const LABEL_OUTLINE: int = 6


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


## Rectángulo del edificio en la manzana que queda abajo a la derecha de la esquina node_id.
static func building_rect(node_id: int) -> Rect2:
	var layout: CityLayout = World.city_layout
	var corner: Vector2 = layout.grid_to_world(World.city_graph.node_grid_position(node_id))
	var far: float = layout.cell_size - layout.street_width / 2.0 - STREET_GAP
	return Rect2(corner + Vector2(far, far) - BUILDING_SIZE, BUILDING_SIZE)


## Negocio cuyo edificio está en world_position; vacío si no hay ninguno.
static func shop_at(world_position: Vector2) -> String:
	var all: Dictionary[String, int] = corners()
	for shop_id: String in all:
		if building_rect(all[shop_id]).grow(STREET_GAP).has_point(world_position):
			return shop_id
	return ""


func _draw() -> void:
	var all: Dictionary[String, int] = corners()
	for shop_id: String in all:
		var rect: Rect2 = building_rect(all[shop_id])
		if shop_id == BAKERY_ID:
			_draw_bakery(rect)
		else:
			_draw_shop(rect, Shops.catalog.find(shop_id))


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
	draw_rect(rect, color)
	draw_rect(rect, OUTLINE_COLOR, false, 3.0)
	var awning: Rect2 = Rect2(rect.position, Vector2(rect.size.x, AWNING_HEIGHT))
	draw_rect(awning, color.darkened(0.35))


func _draw_lock(rect: Rect2) -> void:
	var center: Vector2 = rect.get_center()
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
