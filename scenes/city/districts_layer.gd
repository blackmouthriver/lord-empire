class_name DistrictsLayer
extends Node2D
## Barrios pintados sobre el mapa (HU-34): un color translúcido por barrio y su nombre en el
## centro. Se muestra u oculta con el botón Barrios. Arte de relleno.

const FILL_ALPHA: float = 0.32
## Lado de cada celda del mosaico de barrios.
const CELL_SIZE: float = 120.0
const NAME_FONT_SIZE: int = 64
const NAME_OUTLINE: int = 14
const NAME_COLOR: Color = Color(1.0, 1.0, 1.0)
const OUTLINE_COLOR: Color = Color(0.05, 0.05, 0.1)


func _ready() -> void:
	hide()
	EventBus.districts_view_toggled.connect(func(show_it: bool) -> void: visible = show_it)


func _draw() -> void:
	var size: Vector2 = World.city_layout.map_size()
	# Mosaico: cada celda del color del barrio más cercano a su centro.
	var cells: Vector2i = Vector2i((size / CELL_SIZE).ceil())
	for y: int in cells.y:
		for x: int in cells.x:
			var cell: Rect2 = Rect2(Vector2(x, y) * CELL_SIZE, Vector2.ONE * CELL_SIZE)
			var district: District = World.district_map.district_at(cell.get_center())
			if district == null:
				continue
			var fill: Color = district.color
			fill.a = FILL_ALPHA
			draw_rect(cell, fill)
	for i: int in World.district_map.size():
		_draw_name(World.district_map.district(i))


func _draw_name(district: District) -> void:
	var font: Font = ThemeDB.fallback_font
	var text: String = tr(district.name_key)
	var center: Vector2 = district.center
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
