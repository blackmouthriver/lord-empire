extends Node
## Gestor del manejo del taxi: recibe el comando "ir a", calcula la ruta y mueve el taxi.
##
## Flujo: escena -> request_drive_to() -> Dijkstra (core) -> EventBus -> escenas.
## Al avanzar le avisa a Economy cuántas cuadras recorrió para gastar gasolina.

var _walker: RouteWalker = null
var _route_nodes: Array[int] = []
var _progress: float = 0.0
var _position: Vector2 = Vector2.ZERO


func _ready() -> void:
	place_taxi(World.taxi_start_node)


func _process(delta: float) -> void:
	if is_driving():
		advance(delta)


## Pone el taxi quieto en una intersección (inicio de partida o pruebas).
func place_taxi(node_id: int) -> void:
	_walker = null
	_route_nodes.clear()
	_progress = 0.0
	GameState.taxi_node = node_id
	_position = _node_position(node_id)
	EventBus.taxi_moved.emit(_position, Vector2.ZERO)


## Última intersección por la que pasó el taxi (si va en camino, la del tramo actual).
func current_node() -> int:
	if not is_driving():
		return GameState.taxi_node
	return _route_nodes[_walker.segment_index_at(_progress)]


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
	var lead_cost: float = 0.0
	if is_driving():
		var index: int = _walker.segment_index_at(_progress)
		start_node = _route_nodes[index + 1]
		lead_cost = _walker.cost_to_point(index + 1) - _progress
	var route: Route = Dijkstra.find_route(World.city_graph, start_node, node_id)
	if not route.is_found():
		EventBus.route_not_found.emit(node_id)
		return false
	_start_route(route, lead_cost)
	return true


## Avanza el viaje delta segundos.
func advance(delta: float) -> void:
	if not is_driving():
		return
	var previous_progress: float = _progress
	_progress += delta / Garage.current_spec().seconds_per_unit
	_position = _walker.position_at(_progress)
	EventBus.taxi_moved.emit(_position, _walker.heading_at(_progress))
	# Por cuadra, no por largo dibujado: las calles del mapa no miden todas lo mismo (HU-74).
	Economy.consume(_walker.blocks_at(_progress) - _walker.blocks_at(previous_progress))
	if GameState.stranded:
		_stop_here()
		return
	if _walker.is_finished(_progress):
		var arrived: int = _route_nodes.back()
		place_taxi(arrived)
		EventBus.taxi_route_changed.emit(PackedVector2Array())
		EventBus.taxi_arrived.emit(arrived)


## Arma el recorrido: si el taxi iba a mitad de calle, primero termina ese tramo.
func _start_route(route: Route, lead_cost: float) -> void:
	var points: PackedVector2Array = [_position]
	var costs: Array[float] = []
	_route_nodes = [GameState.taxi_node]
	if lead_cost > 0.0 or route.nodes.size() == 1:
		points.append(_node_position(route.nodes[0]))
		costs.append(maxf(lead_cost, 0.0))
		_route_nodes.append(route.nodes[0])
	for i: int in range(1, route.nodes.size()):
		points.append(_node_position(route.nodes[i]))
		costs.append(World.city_graph.edge_weight(route.nodes[i - 1], route.nodes[i]))
		_route_nodes.append(route.nodes[i])
	_walker = RouteWalker.new(points, costs)
	_progress = 0.0
	EventBus.taxi_route_changed.emit(points)


## Sin gasolina: el taxi se queda donde está y se borra la ruta.
func _stop_here() -> void:
	_walker = null
	_route_nodes.clear()
	_progress = 0.0
	EventBus.taxi_route_changed.emit(PackedVector2Array())


func _node_position(node_id: int) -> Vector2:
	return World.city_layout.grid_to_world(World.city_graph.node_grid_position(node_id))
