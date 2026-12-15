class_name CityMapView
extends Node2D
## Dibuja el barrio a partir de World: suelo, manzanas, calles, sentidos e intersecciones.
##
## Arte de relleno: rectángulos y líneas. Se dibuja una sola vez; Godot guarda el resultado.

const GROUND_COLOR: Color = Color(0.36, 0.55, 0.32)
const BLOCK_COLOR: Color = Color(0.86, 0.78, 0.64)
const ROOF_COLOR: Color = Color(0.72, 0.42, 0.33)
const STREET_COLOR: Color = Color(0.25, 0.26, 0.3)
const AVENUE_COLOR: Color = Color(0.32, 0.33, 0.38)
const LANE_COLOR: Color = Color(0.95, 0.85, 0.3)
const INTERSECTION_COLOR: Color = Color(0.3, 0.31, 0.35)
const ARROW_COLOR: Color = Color(1.0, 1.0, 1.0, 0.85)
## Parte de la manzana que ocupa el techo del edificio de relleno.
const ROOF_INSET_RATIO: float = 0.18
## Peso por debajo del cual una calle se dibuja como avenida (más rápida).
const AVENUE_WEIGHT: float = 1.0
const LANE_WIDTH: float = 3.0
const ARROW_SIZE: float = 12.0
const STATION_SIZE: Vector2 = Vector2(64.0, 64.0)
const STATION_COLOR: Color = Color(0.85, 0.15, 0.15)
const PUMP_SIZE: Vector2 = Vector2(22.0, 34.0)
const PUMP_COLOR: Color = Color(1.0, 1.0, 1.0)


func _draw() -> void:
	var layout: CityLayout = World.city_layout
	draw_rect(layout.map_rect(), GROUND_COLOR)
	_draw_blocks(layout)
	_draw_streets(layout)
	_draw_intersections(layout)
	_draw_gas_stations(layout)


func _draw_blocks(layout: CityLayout) -> void:
	for block: Rect2 in layout.block_rects():
		draw_rect(block, BLOCK_COLOR)
		var inset: float = block.size.x * ROOF_INSET_RATIO
		draw_rect(block.grow(-inset), ROOF_COLOR)


func _draw_streets(layout: CityLayout) -> void:
	var graph: CityGraph = World.city_graph
	for street: Street in graph.streets():
		var start: Vector2 = layout.grid_to_world(graph.node_grid_position(street.from_id))
		var end: Vector2 = layout.grid_to_world(graph.node_grid_position(street.to_id))
		var color: Color = AVENUE_COLOR if street.weight < AVENUE_WEIGHT else STREET_COLOR
		draw_line(start, end, color, layout.street_width)
		if street.one_way:
			_draw_arrow(start, end)
		else:
			draw_dashed_line(start, end, LANE_COLOR, LANE_WIDTH, ARROW_SIZE)


func _draw_arrow(start: Vector2, end: Vector2) -> void:
	var direction: Vector2 = (end - start).normalized()
	var tip: Vector2 = (start + end) / 2.0 + direction * ARROW_SIZE
	var side: Vector2 = direction.orthogonal() * ARROW_SIZE
	var back: Vector2 = tip - direction * ARROW_SIZE * 2.0
	draw_colored_polygon(PackedVector2Array([tip, back + side, back - side]), ARROW_COLOR)


func _draw_intersections(layout: CityLayout) -> void:
	var graph: CityGraph = World.city_graph
	var half: float = layout.street_width / 2.0
	for node_id: int in graph.node_ids():
		var center: Vector2 = layout.grid_to_world(graph.node_grid_position(node_id))
		draw_rect(
			Rect2(center - Vector2(half, half), Vector2(half, half) * 2.0), INTERSECTION_COLOR
		)


## Gasolinera de relleno: cuadro rojo con una bomba blanca, en la esquina de la manzana.
func _draw_gas_stations(layout: CityLayout) -> void:
	var corner_offset: Vector2 = Vector2(layout.street_width, layout.street_width) / 2.0
	for station: int in World.gas_stations:
		var center: Vector2 = layout.grid_to_world(World.city_graph.node_grid_position(station))
		var box: Rect2 = Rect2(center + corner_offset, STATION_SIZE)
		draw_rect(box, STATION_COLOR)
		draw_rect(Rect2(box.get_center() - PUMP_SIZE / 2.0, PUMP_SIZE), PUMP_COLOR)
