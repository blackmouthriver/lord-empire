class_name CityMapView
extends Node2D
## Dibuja el barrio a partir de World: suelo, manzanas, calles, sentidos e intersecciones.
##
## Manzanas con casas, edificios, torres y parques (HU-76, BlockArt). Se dibuja una sola vez;
## Godot guarda el resultado.

const STREET_COLOR: Color = Color(0.25, 0.26, 0.3)
const AVENUE_COLOR: Color = Color(0.32, 0.33, 0.38)
const LANE_COLOR: Color = Color(0.95, 0.85, 0.3)
const ARROW_COLOR: Color = Color(1.0, 1.0, 1.0, 0.85)
## Peso por debajo del cual una calle se dibuja como avenida (más rápida).
const AVENUE_WEIGHT: float = 1.0
## Las avenidas se ven más anchas que las calles (HU-74); el camellón va en medio.
const AVENUE_WIDTH_RATIO: float = 1.3
const LANE_WIDTH: float = 3.0
## Las intersecciones son círculos un poco más anchos que la calle para tapar las uniones.
const INTERSECTION_RATIO: float = 1.0
const ARROW_SIZE: float = 12.0
const STATION_SIZE: Vector2 = Vector2(110.0, 110.0)
const STATION_GAP: float = 6.0
## Dónde va el texto del letrero dentro de la gasolinera (proporción del ancho).
const STATION_SIGN_OFFSET: Vector2 = Vector2(0.23, 0.39)
const STATION_SIGN_WIDTH: float = 0.54
const SIGN_FONT_SIZE: int = 11
const GAS_SIGN_KEY: String = "MAP_GAS"


func _draw() -> void:
	var layout: CityLayout = World.city_layout
	var landmarks: CityLandmarks = World.landmarks
	TerrainArt.draw_ground(self, layout)
	_draw_blocks(layout)
	TerrainArt.draw_river(self, layout, landmarks)
	# Las intersecciones van debajo de las calles: tapan las uniones en ángulo sin manchar las
	# avenidas.
	_draw_intersections(layout)
	_draw_streets(layout)
	TerrainArt.draw_bridges(self, layout, landmarks)
	for avenue: CityLandmarks.Avenue in landmarks.avenues():
		LandmarkArt.draw_avenue(self, layout, avenue, landmarks.river_row)
	TerrainArt.draw_glorietas(self, layout, landmarks)
	_draw_gas_stations(layout)


func _draw_blocks(layout: CityLayout) -> void:
	var occupied: Dictionary[Vector2i, bool] = _occupied_cells()
	for y: int in layout.rows - 1:
		for x: int in layout.columns - 1:
			var cell: Vector2i = Vector2i(x, y)
			if World.landmarks.is_river(cell):
				continue
			var district: District = World.district_map.district_at(cell)
			var tint: Color = district.color if district != null else BlockArt.SIDEWALK_COLOR
			var quad: PackedVector2Array = layout.block_quad(cell)
			var rect: Rect2 = layout.block_rect(cell)
			var landmark: CityLandmarks.Landmark = World.landmarks.landmark_at(cell)
			BlockArt.draw_block(
				self, quad, rect, cell, occupied.has(cell) or landmark != null, tint
			)
			if landmark != null:
				LandmarkArt.draw_block(self, rect.grow(-BlockArt.SIDEWALK), cell, landmark)


## Celdas cuya manzana (abajo a la derecha de la esquina) tiene un edificio del juego: negocio,
## casa, propiedad, sede o gasolinera. Esas no llevan relleno para no taparlos.
func _occupied_cells() -> Dictionary[Vector2i, bool]:
	var nodes: Array[int] = []
	nodes.append_array(ShopsLayer.corners().values())
	nodes.append_array(World.gas_stations)
	nodes.append(Headquarters.node())
	for home: HomeSpec in Housing.catalog().homes():
		nodes.append(home.node)
	for info: RentalSpec in Rentals.specs():
		nodes.append(info.node)
	var cells: Dictionary[Vector2i, bool] = {}
	for node_id: int in nodes:
		cells[World.city_graph.node_grid_position(node_id)] = true
	return cells


func _draw_streets(layout: CityLayout) -> void:
	var graph: CityGraph = World.city_graph
	for street: Street in graph.streets():
		var start: Vector2 = layout.grid_to_world(graph.node_grid_position(street.from_id))
		var end: Vector2 = layout.grid_to_world(graph.node_grid_position(street.to_id))
		var avenue: bool = street.weight < AVENUE_WEIGHT
		var width: float = layout.street_width * (AVENUE_WIDTH_RATIO if avenue else 1.0)
		draw_line(start, end, AVENUE_COLOR if avenue else STREET_COLOR, width)
		if street.one_way:
			_draw_arrow(start, end)
		elif not avenue:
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
		draw_circle(center, half * INTERSECTION_RATIO, STREET_COLOR)


## Gasolinera (HU-76): techo con letrero, bombas y franja de color, en la esquina de la manzana.
func _draw_gas_stations(layout: CityLayout) -> void:
	var font: Font = ThemeDB.fallback_font
	for station: int in World.gas_stations:
		var cell: Vector2i = World.city_graph.node_grid_position(station)
		var box: Rect2 = layout.place_in_block(cell, STATION_SIZE, Vector2.ZERO, STATION_GAP)
		draw_texture_rect(StreetArt.texture("buildings/gas_station"), box, false)
		var at: Vector2 = box.position + STATION_SIGN_OFFSET * box.size.x
		var width: float = box.size.x * STATION_SIGN_WIDTH
		var align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER
		draw_string(font, at, tr(GAS_SIGN_KEY), align, width, SIGN_FONT_SIZE, Color.WHITE)
