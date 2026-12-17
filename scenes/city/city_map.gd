class_name CityMapView
extends Node2D
## Dibuja la ciudad real (HU-74) a partir de World: suelo, parques, agua, edificios de relleno,
## calles con su forma y su ancho según la clase, sentidos, nombres de calles, lugares famosos,
## glorietas y gasolineras.
##
## El mapa es grande: cada capa se parte en pedazos (MapChunk) y cada cosa va en el pedazo de
## su centro, así Godot solo dibuja lo que entra en la pantalla. Se dibuja una sola vez.

const CHUNK_SIZE: float = 1024.0
const ROAD_WIDTHS: Dictionary[String, float] = {
	"motorway": 56.0,
	"trunk": 52.0,
	"primary": 48.0,
	"secondary": 42.0,
	"tertiary": 36.0,
}
const DEFAULT_ROAD_WIDTH: float = 36.0
const ROAD_COLOR: Color = Color(0.3, 0.31, 0.35)
const AVENUE_COLOR: Color = Color(0.36, 0.37, 0.42)
const CURB_COLOR: Color = Color(0.95, 0.93, 0.88)
const CURB_WIDTH: float = 6.0
const LANE_COLOR: Color = Color(0.95, 0.85, 0.3)
const AVENUE_LANE_COLOR: Color = Color(0.92, 0.92, 0.92, 0.7)
const LANE_WIDTH: float = 3.0
const DASH: float = 14.0
const ARROW_COLOR: Color = Color(1.0, 1.0, 1.0, 0.85)
const ARROW_SIZE: float = 10.0
## Solo llevan flecha y nombre los tramos de al menos este largo.
const ARROW_MIN_LENGTH: float = 90.0
const NAME_MIN_LENGTH: float = 220.0
## Un mismo nombre de calle no se repite más cerca que esto.
const NAME_SPACING: float = 900.0
const NAME_CHAR_WIDTH: float = 8.5
const STATION_SIZE: Vector2 = Vector2(96.0, 96.0)
## Dónde va el texto del letrero dentro de la gasolinera (proporción del ancho).
const STATION_SIGN_OFFSET: Vector2 = Vector2(0.23, 0.39)
const STATION_SIGN_WIDTH: float = 0.54
const SIGN_FONT_SIZE: int = 11
const GAS_SIGN_KEY: String = "MAP_GAS"
const STATION_SHADOW_HEIGHT: float = 24.0


func _ready() -> void:
	BuildingSpots.reserve_all()
	_add_layer("Ground", _bucket_areas(), _paint_ground)
	_add_layer("Terrain", _bucket_terrain(), _paint_terrain)
	var streets: Dictionary = _bucket_streets()
	_add_layer("Curbs", streets, _paint_curbs)
	_add_layer("Roads", streets, _paint_roads)
	_add_layer("Marks", streets, _paint_marks)
	# Los edificios van sobre las calles: con perspectiva, su frente tapa un poco la calle de
	# atrás. Todas las sombras antes que todos los edificios.
	var lots: Dictionary = _bucket_lots()
	_add_layer("LotShadows", lots, _paint_lot_shadows)
	_add_layer("Lots", lots, _paint_lots)
	_add_layer("Names", _bucket_names(), _paint_names, false)
	_add_layer("Places", _bucket_places(), _paint_places, false)


## Ancho de una calle de clase kind.
static func road_width(kind: String) -> float:
	return ROAD_WIDTHS.get(kind, DEFAULT_ROAD_WIDTH)


func _add_layer(
	layer_name: String, buckets: Dictionary, painter: Callable, batched: bool = true
) -> void:
	var layer: Node2D = Node2D.new()
	layer.name = layer_name
	add_child(layer)
	for cell: Vector2i in buckets:
		var area: Rect2 = Rect2(Vector2(cell) * CHUNK_SIZE, Vector2.ONE * CHUNK_SIZE)
		var items: Array = buckets[cell]
		layer.add_child(MapChunk.new(area, painter.bind(items), batched))


static func _cell_of(point: Vector2) -> Vector2i:
	return Vector2i((point / CHUNK_SIZE).floor())


static func _push(buckets: Dictionary, point: Vector2, item: Variant) -> void:
	var cell: Vector2i = _cell_of(point)
	if not buckets.has(cell):
		buckets[cell] = []
	(buckets[cell] as Array).append(item)


func _bucket_areas() -> Dictionary:
	var buckets: Dictionary = {}
	var last: Vector2i = _cell_of(World.city_layout.map_size())
	for y: int in last.y + 1:
		for x: int in last.x + 1:
			buckets[Vector2i(x, y)] = [true]
	return buckets


func _bucket_terrain() -> Dictionary:
	var buckets: Dictionary = {}
	for shape: PackedVector2Array in World.parks:
		_push(buckets, TerrainArt.bounds(shape).get_center(), [true, shape])
	for shape: PackedVector2Array in World.water:
		_push(buckets, TerrainArt.bounds(shape).get_center(), [false, shape])
	return buckets


func _bucket_lots() -> Dictionary:
	var buckets: Dictionary = {}
	for index: int in World.lot_positions.size():
		var point: Vector2 = World.lot_positions[index]
		if not BuildingSpots.is_near_building(point):
			_push(buckets, point, index)
	return buckets


func _bucket_streets() -> Dictionary:
	var buckets: Dictionary = {}
	for street: Street in World.city_graph.streets():
		if street.points.size() >= 2:
			_push(buckets, TerrainArt.bounds(street.points).get_center(), street)
	return buckets


## Nombres de calles: en el tramo más largo de cada calle con nombre, sin repetir el mismo
## nombre muy cerca.
func _bucket_names() -> Dictionary:
	var buckets: Dictionary = {}
	var placed: Dictionary[String, PackedVector2Array] = {}
	var streets: Array[Street] = World.city_graph.streets().duplicate()
	streets.sort_custom(func(a: Street, b: Street) -> bool: return a.length() > b.length())
	for street: Street in streets:
		if street.name.is_empty():
			continue
		var segment: Array[Vector2] = _longest_segment(street.points)
		var length: float = segment[0].distance_to(segment[1])
		if length < maxf(NAME_MIN_LENGTH, street.name.length() * NAME_CHAR_WIDTH):
			continue
		var middle: Vector2 = (segment[0] + segment[1]) / 2.0
		var others: PackedVector2Array = placed.get(street.name, PackedVector2Array())
		if _is_close(others, middle, NAME_SPACING):
			continue
		others.append(middle)
		placed[street.name] = others
		_push(buckets, middle, [segment[0], segment[1], street.name])
	return buckets


func _bucket_places() -> Dictionary:
	var buckets: Dictionary = {}
	for landmark: CityLandmarks.Landmark in World.landmarks.landmarks():
		_push(buckets, landmark.at, landmark)
	for glorieta: CityLandmarks.Landmark in World.landmarks.glorietas():
		_push(buckets, glorieta.at, glorieta)
	for station: int in World.gas_stations:
		_push(buckets, BuildingSpots.center("gas:%d" % station, station), station)
	return buckets


static func _longest_segment(points: PackedVector2Array) -> Array[Vector2]:
	var best: Array[Vector2] = [points[0], points[1]]
	for i: int in range(1, points.size()):
		if points[i - 1].distance_to(points[i]) > best[0].distance_to(best[1]):
			best = [points[i - 1], points[i]]
	return best


static func _is_close(points: PackedVector2Array, point: Vector2, distance: float) -> bool:
	for other: Vector2 in points:
		if other.distance_to(point) < distance:
			return true
	return false


func _paint_ground(canvas: BatchCanvas, area: Rect2, _items: Array) -> void:
	TerrainArt.draw_ground(canvas, area.intersection(World.city_layout.map_rect()))


func _paint_terrain(canvas: BatchCanvas, _area: Rect2, items: Array) -> void:
	for item: Array in items:
		if item[0]:
			TerrainArt.draw_park(canvas, item[1])
		else:
			TerrainArt.draw_water(canvas, item[1])


func _paint_lot_shadows(canvas: BatchCanvas, _area: Rect2, items: Array) -> void:
	for index: int in items:
		BlockArt.draw_lot_shadow(canvas, World.lot_positions[index], World.lot_kinds[index], index)


func _paint_lots(canvas: BatchCanvas, _area: Rect2, items: Array) -> void:
	for index: int in items:
		BlockArt.draw_lot(canvas, World.lot_positions[index], World.lot_kinds[index], index)


## Banqueta: la calle un poco más ancha y clara, debajo de todas las calles.
func _paint_curbs(canvas: BatchCanvas, _area: Rect2, items: Array) -> void:
	for street: Street in items:
		_stroke(canvas, street.points, road_width(street.kind) + CURB_WIDTH * 2.0, CURB_COLOR)


func _paint_roads(canvas: BatchCanvas, _area: Rect2, items: Array) -> void:
	for street: Street in items:
		var color: Color = AVENUE_COLOR if street.is_avenue() else ROAD_COLOR
		_stroke(canvas, street.points, road_width(street.kind), color)


## Líneas de carril y flechas de sentido único.
func _paint_marks(canvas: BatchCanvas, _area: Rect2, items: Array) -> void:
	for street: Street in items:
		var lane: Color = AVENUE_LANE_COLOR if street.is_avenue() else LANE_COLOR
		for i: int in range(1, street.points.size()):
			var start: Vector2 = street.points[i - 1]
			var end: Vector2 = street.points[i]
			if street.one_way:
				if start.distance_to(end) >= ARROW_MIN_LENGTH:
					_draw_arrow(canvas, start, end)
			else:
				canvas.draw_dashed_line(start, end, lane, LANE_WIDTH, DASH)


func _paint_names(canvas: CanvasItem, _area: Rect2, items: Array) -> void:
	for item: Array in items:
		LandmarkArt.draw_street_name(canvas, item[0], item[1], item[2])


func _paint_places(canvas: CanvasItem, _area: Rect2, items: Array) -> void:
	for item: Variant in items:
		if item is int:
			_draw_gas_station(canvas, item)
		elif World.landmarks.glorietas().has(item):
			LandmarkArt.draw_glorieta(canvas, item, AVENUE_COLOR)
		else:
			LandmarkArt.draw_landmark(canvas, item)


## Calle gruesa con las uniones redondas para que las curvas no se vean cortadas.
static func _stroke(
	canvas: BatchCanvas, points: PackedVector2Array, width: float, color: Color
) -> void:
	canvas.draw_polyline(points, color, width)
	for point: Vector2 in points:
		canvas.draw_circle(point, width / 2.0, color)


static func _draw_arrow(canvas: BatchCanvas, start: Vector2, end: Vector2) -> void:
	var direction: Vector2 = (end - start).normalized()
	var tip: Vector2 = (start + end) / 2.0 + direction * ARROW_SIZE
	var side: Vector2 = direction.orthogonal() * ARROW_SIZE
	var back: Vector2 = tip - direction * ARROW_SIZE * 2.0
	canvas.draw_colored_polygon(PackedVector2Array([tip, back + side, back - side]), ARROW_COLOR)


## Gasolinera (HU-76): techo con letrero, bombas y franja de color, en el lote junto a su cruce.
func _draw_gas_station(canvas: CanvasItem, station: int) -> void:
	var font: Font = ThemeDB.fallback_font
	var box: Rect2 = BuildingSpots.rect("gas:%d" % station, station, STATION_SIZE)
	var shadow: BatchCanvas = BatchCanvas.new()
	BuildingArt.draw_shadow(shadow, box, STATION_SHADOW_HEIGHT)
	shadow.flush(canvas)
	canvas.draw_texture_rect(StreetArt.texture("buildings/gas_station"), box, false)
	var at: Vector2 = box.position + STATION_SIGN_OFFSET * box.size.x
	var width: float = box.size.x * STATION_SIGN_WIDTH
	var align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER
	canvas.draw_string(font, at, tr(GAS_SIGN_KEY), align, width, SIGN_FONT_SIZE, Color.WHITE)
