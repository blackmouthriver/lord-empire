extends Node
## Gestor del manejo del taxi: recibe el comando "ir a", calcula la ruta y mueve el taxi.
##
## Flujo: escena -> request_drive_to() -> Dijkstra (core) -> EventBus -> escenas.
## Al avanzar le avisa a Economy cuántas cuadras recorrió para gastar gasolina.

var _walker: RouteWalker = null
## Para cada tramo del recorrido: cruce desde el que viene y punto donde termina su calle.
var _segment_from: Array[int] = []
var _segment_street_end: Array[int] = []
## Cruces del recorrido en orden (el primero es donde arrancó).
var _route_nodes: Array[int] = []
var _progress: float = 0.0
var _position: Vector2 = Vector2.ZERO


func _ready() -> void:
	place_taxi(World.taxi_start_node)


func _process(delta: float) -> void:
	if is_driving():
		advance(delta)


## Pone el taxi quieto en un cruce (inicio de partida o pruebas).
func place_taxi(node_id: int) -> void:
	_clear_route()
	GameState.taxi_node = node_id
	_position = World.city_graph.node_position(node_id)
	EventBus.taxi_moved.emit(_position, Vector2.ZERO)


## Último cruce por el que pasó el taxi (si va en camino, el del inicio de la calle actual).
func current_node() -> int:
	if not is_driving():
		return GameState.taxi_node
	return _segment_from[_walker.segment_index_at(_progress)]


## true si el taxi va en camino.
func is_driving() -> bool:
	return _walker != null


## Posición actual del taxi en el mundo.
func taxi_position() -> Vector2:
	return _position


## Comando: llevar el taxi a node_id por la ruta más corta.
## false si no hay ruta, si el taxi está varado sin gasolina, si está averiado o si lo maneja
## un conductor (HU-54).
func request_drive_to(node_id: int) -> bool:
	if GameState.stranded or GameState.broken or Chauffeur.has_driver():
		return false
	var start_node: int = GameState.taxi_node
	var lead: PackedVector2Array = PackedVector2Array([_position])
	var lead_cost: float = 0.0
	if is_driving():
		# Primero termina la calle en la que va.
		var index: int = _walker.segment_index_at(_progress)
		var end_point: int = _segment_street_end[index]
		start_node = _route_nodes[_route_nodes.find(_segment_from[index]) + 1]
		for point: int in range(index + 1, end_point + 1):
			lead.append(_walker.point(point))
		lead_cost = _walker.cost_to_point(end_point) - _progress
	var route: Route = Dijkstra.find_route(World.city_graph, start_node, node_id)
	if not route.is_found():
		EventBus.route_not_found.emit(node_id)
		return false
	_start_route(route, lead, lead_cost)
	return true


## Avanza el viaje delta segundos.
func advance(delta: float) -> void:
	if not is_driving():
		return
	var previous: Vector2 = _position
	_progress += delta / Garage.current_spec().seconds_per_unit
	_position = _walker.position_at(_progress)
	EventBus.taxi_moved.emit(_position, _walker.heading_at(_progress))
	Economy.consume(World.city_layout.blocks(previous.distance_to(_position)))
	if GameState.stranded:
		_stop_here()
		return
	if _walker.is_finished(_progress):
		var arrived: int = _route_nodes.back()
		place_taxi(arrived)
		EventBus.taxi_route_changed.emit(PackedVector2Array())
		EventBus.taxi_arrived.emit(arrived)


## Arma el recorrido por la forma de las calles; lead es el resto de la calle en la que iba.
func _start_route(route: Route, lead: PackedVector2Array, lead_cost: float) -> void:
	var from_node: int = GameState.taxi_node if lead.size() < 2 else current_node()
	var walker: RouteWalker = MapPaths.build_walker(World.city_graph, route.nodes)
	var points: PackedVector2Array = PackedVector2Array([_position])
	var costs: Array[float] = []
	_segment_from.clear()
	_segment_street_end.clear()
	_route_nodes = [from_node]
	if lead.size() >= 2 or route.nodes.size() == 1:
		_append_lead(points, costs, lead, lead_cost, route.nodes[0], from_node)
	else:
		_route_nodes = [route.nodes[0]]
	_append_walker(points, costs, walker, route.nodes)
	_walker = RouteWalker.new(points, costs)
	_progress = 0.0
	EventBus.taxi_route_changed.emit(points)


func _append_lead(
	points: PackedVector2Array,
	costs: Array[float],
	lead: PackedVector2Array,
	lead_cost: float,
	first: int,
	from_node: int
) -> void:
	var tail: PackedVector2Array = lead.slice(1)
	if tail.is_empty():
		tail.append(World.city_graph.node_position(first))
	for point: Vector2 in tail:
		points.append(point)
		costs.append(maxf(lead_cost, 0.0) / tail.size())
		_segment_from.append(from_node)
		_segment_street_end.append(points.size() - 1)
	_route_nodes.append(first)


func _append_walker(
	points: PackedVector2Array, costs: Array[float], walker: RouteWalker, nodes: Array[int]
) -> void:
	var street: int = 0
	for i: int in range(1, walker.point_count()):
		points.append(walker.point(i))
		costs.append(walker.cost_to_point(i) - walker.cost_to_point(i - 1))
		_segment_from.append(nodes[street])
		_segment_street_end.append(-1)
		if walker.point(i).is_equal_approx(World.city_graph.node_position(nodes[street + 1])):
			street += 1
			_route_nodes.append(nodes[street])
			_close_street(points.size() - 1)
			if street >= nodes.size() - 1:
				break


## Marca en qué punto termina la calle de los tramos que todavía no lo saben.
func _close_street(end_point: int) -> void:
	for j: int in range(_segment_street_end.size() - 1, -1, -1):
		if _segment_street_end[j] != -1:
			break
		_segment_street_end[j] = end_point


func _clear_route() -> void:
	_walker = null
	_segment_from.clear()
	_segment_street_end.clear()
	_route_nodes.clear()
	_progress = 0.0


## Sin gasolina: el taxi se queda donde está y se borra la ruta.
func _stop_here() -> void:
	_clear_route()
	EventBus.taxi_route_changed.emit(PackedVector2Array())
