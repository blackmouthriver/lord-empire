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
	# Cada manzana con sus calles alrededor, del color del barrio de su esquina de arriba.
	for y: int in layout.rows - 1:
		for x: int in layout.columns - 1:
			var cell: Vector2i = Vector2i(x, y)
			var district: District = World.district_map.district_at(cell)
			if district == null:
				continue
			var fill: Color = district.color
			fill.a = FILL_ALPHA
			var area: PackedVector2Array = [
				layout.grid_to_world(cell),
				layout.grid_to_world(cell + Vector2i(1, 0)),
				layout.grid_to_world(cell + Vector2i(1, 1)),
				layout.grid_to_world(cell + Vector2i(0, 1)),
			]
			draw_colored_polygon(area, fill)
	for i: int in World.district_map.size():
		_draw_name(World.district_map.district(i), layout)


func _draw_name(district: District, layout: CityLayout) -> void:
	var font: Font = ThemeDB.fallback_font
	var text: String = tr(district.name_key)
	var center: Vector2 = layout.grid_point(district.center())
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
