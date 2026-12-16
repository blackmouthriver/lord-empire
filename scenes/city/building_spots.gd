class_name BuildingSpots
extends RefCounted
## Dónde va cada edificio del juego en el mapa real (HU-74): negocios, sede, casas, propiedades
## y gasolineras se paran en el lote libre más cercano a su cruce, sin pisarse entre ellos. Los
## lotes vienen del mapa (World.lot_positions) y quedan apartados de las calles.
##
## Cada edificio tiene una clave ("shop:bakery", "hq"…): el lote se aparta la primera vez y se
## repite después, así el mismo edificio no salta de lugar.

## Radio alrededor de un lote apartado donde no se dibujan edificios de relleno.
const CLEAR_RADIUS: float = 70.0
## Si el mapa no trae lotes, el edificio va a este desplazamiento de su cruce.
const FALLBACK_OFFSET: Vector2 = Vector2(60.0, 60.0)

static var _spots: Dictionary[String, Vector2] = {}
static var _nodes: Dictionary[String, int] = {}
static var _taken: Dictionary[int, bool] = {}


## Centro del edificio key que pertenece al cruce node_id.
static func center(key: String, node_id: int) -> Vector2:
	if _spots.has(key) and _nodes[key] == node_id:
		return _spots[key]
	var origin: Vector2 = World.city_graph.node_position(node_id)
	var best: int = -1
	var best_distance: float = INF
	var lots: PackedVector2Array = World.lot_positions
	for index: int in lots.size():
		if _taken.has(index):
			continue
		var distance: float = origin.distance_squared_to(lots[index])
		if distance < best_distance:
			best_distance = distance
			best = index
	var spot: Vector2 = origin + FALLBACK_OFFSET
	if best >= 0:
		_taken[best] = true
		spot = lots[best]
	_spots[key] = spot
	_nodes[key] = node_id
	return spot


## Rectángulo de tamaño size centrado en el lugar del edificio key.
static func rect(key: String, node_id: int, size: Vector2) -> Rect2:
	return Rect2(center(key, node_id) - size / 2.0, size)


## Aparta de una vez los lugares de todos los edificios del juego, siempre en el mismo orden,
## para que no dependan de qué capa se dibuja primero.
static func reserve_all() -> void:
	for station: int in World.gas_stations:
		center("gas:%d" % station, station)
	center("hq", Headquarters.node())
	var shops: Dictionary[String, int] = ShopsLayer.corners()
	for shop_id: String in shops:
		center("shop:" + shop_id, shops[shop_id])
	for home: HomeSpec in Housing.catalog().homes():
		center("home:" + home.id, home.node)
	for info: RentalSpec in Rentals.specs():
		center("rental:" + info.id, info.node)


## true si point queda cerca de algún edificio del juego (ahí no va relleno).
static func is_near_building(point: Vector2) -> bool:
	for spot: Vector2 in _spots.values():
		if spot.distance_to(point) < CLEAR_RADIUS:
			return true
	return false


## Olvida los lugares apartados (al cambiar de ciudad o en pruebas).
static func reset() -> void:
	_spots.clear()
	_nodes.clear()
	_taken.clear()
