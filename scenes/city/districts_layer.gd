class_name DistrictsLayer
extends Node2D
## Barrios pintados sobre el mapa (HU-34): un color translúcido por barrio y su nombre en el
## centro. Se muestra u oculta con el botón Barrios. Arte de relleno.

const FILL_ALPHA: float = 0.32
const NAME_FONT_SIZE: int = 64
const NAME_OUTLINE: int = 14
const NAME_COLOR: Color = Color(1.0, 1.0, 1.0)
const OUTLINE_COLOR: Color = Color(0.05, 0.05, 0.1)


func _ready() -> void:
	hide()
	EventBus.districts_view_toggled.connect(func(show_it: bool) -> void: visible = show_it)


func _draw() -> void:
	var layout: CityLayout = World.city_layout
	var half: Vector2 = Vector2(layout.cell_size, layout.cell_size) / 2.0
	for node_id: int in World.city_graph.node_ids():
		var district: District = World.district_of_node(node_id)
		if district == null:
			continue
		var cell: Vector2i = World.city_graph.node_grid_position(node_id)
		var fill: Color = district.color
		fill.a = FILL_ALPHA
		draw_rect(Rect2(layout.grid_to_world(cell) - half, half * 2.0), fill)
	for i: int in World.district_map.size():
		_draw_name(World.district_map.district(i), layout)


func _draw_name(district: District, layout: CityLayout) -> void:
	var font: Font = ThemeDB.fallback_font
	var text: String = tr(district.name_key)
	var center: Vector2 = layout.grid_to_world(Vector2i.ZERO) + district.center() * layout.cell_size
	var text_size: Vector2 = font.get_string_size(
		text, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_FONT_SIZE
	)
	var origin: Vector2 = center + Vector2(-text_size.x / 2.0, NAME_FONT_SIZE / 3.0)
	draw_string_outline(
		font,
		origin,
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		NAME_FONT_SIZE,
		NAME_OUTLINE,
		OUTLINE_COLOR
	)
	draw_string(font, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_FONT_SIZE, NAME_COLOR)
