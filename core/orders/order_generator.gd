class_name OrderGenerator
extends RefCounted
## Crea pedidos al azar (con RandomNumberGenerator recibido) sobre el grafo del barrio.
##
## Garantiza que origen y destino sean distintos y que exista ruta entre ellos. En el mapa
## real (HU-74) los pedidos salen cerca del taxi del jugador (focus) y no van demasiado lejos.
## La distancia del pedido son cuadras reales de la ruta (CityGraph.path_blocks).

## Cruce cerca del cual salen los pedidos; -1 = en cualquier parte.
var focus: int = -1
## Busca rutas (from, to) -> Route; si no es válido usa Dijkstra (la simulación pasa su caché).
var router: Callable = Callable()

var _graph: CityGraph
var _rules: OrderRules
var _rng: RandomNumberGenerator
## Cruces a menos de cierto radio de cada cruce (las posiciones no cambian): "id:radio" -> lista.
var _near_cache: Dictionary[String, Array] = {}


func _init(graph: CityGraph, rules: OrderRules, rng: RandomNumberGenerator) -> void:
	_graph = graph
	_rules = rules
	_rng = rng


## Crea un pedido con ese id en el momento now; null si el grafo no tiene ningún viaje posible.
func generate(order_id: int, now: float) -> Order:
	var origins: Array[int] = _origins()
	while not origins.is_empty():
		var origin: int = origins.pop_at(_rng.randi_range(0, origins.size() - 1))
		var route: Route = _route_near(origin)
		if route == null:
			var destinations: Array[int] = _reachable_from(origin)
			if destinations.is_empty():
				continue
			var destination: int = destinations[_rng.randi_range(0, destinations.size() - 1)]
			route = _find(origin, destination)
		return _build(order_id, route, now)
	return null


## Ruta a un destino al azar a menos de max_trip_blocks de origin; null si no hay tope o
## ninguno cercano tiene camino.
func _route_near(origin: int) -> Route:
	if _rules.max_trip_blocks <= 0.0:
		return null
	var candidates: Array = _within(origin, _rules.max_trip_blocks).duplicate()
	while not candidates.is_empty():
		var destination: int = candidates.pop_at(_rng.randi_range(0, candidates.size() - 1))
		var route: Route = _find(origin, destination)
		if route.is_found():
			return route
	return null


func _find(from_id: int, to_id: int) -> Route:
	if router.is_valid():
		return router.call(from_id, to_id)
	return Dijkstra.find_route(_graph, from_id, to_id)


## Cruces (sin contar center_id) a menos de radius_blocks cuadras en línea recta.
func _within(center_id: int, radius_blocks: float) -> Array:
	var key: String = "%d:%f" % [center_id, radius_blocks]
	if not _near_cache.has(key):
		var center: Vector2 = _graph.node_position(center_id)
		var radius: float = radius_blocks * _graph.block_px
		_near_cache[key] = _graph.node_ids().filter(
			func(id: int) -> bool:
				return id != center_id and _graph.node_position(id).distance_to(center) <= radius
		)
	return _near_cache[key]


func _build(order_id: int, route: Route, now: float) -> Order:
	var distance: int = _graph.path_blocks(route.nodes)
	var order: Order = Order.new(order_id, route.nodes[0], route.nodes[-1], distance)
	order.pay = _rules.pay_for(distance)
	order.time_limit_s = _rules.time_limit_for(distance)
	order.created_at = now
	order.expires_at = now + _rules.expire_s
	return order


## Cruces donde puede salir un pedido: el foco y los que están a menos de spawn_radius_blocks
## de él. Si no hay foco o ninguno queda cerca, todos.
func _origins() -> Array[int]:
	if focus < 0 or not _graph.has_node(focus) or _rules.spawn_radius_blocks <= 0.0:
		return _graph.node_ids()
	var result: Array[int] = [focus]
	result.append_array(_within(focus, _rules.spawn_radius_blocks))
	return result


## Intersecciones alcanzables desde origin (sin incluirla), en orden de búsqueda.
func _reachable_from(origin: int) -> Array[int]:
	var seen: Dictionary = {origin: true}
	var queue: Array[int] = [origin]
	var result: Array[int] = []
	while not queue.is_empty():
		var current: int = queue.pop_front()
		for next_id: int in _graph.neighbors(current):
			if seen.has(next_id) or is_inf(_graph.edge_weight(current, next_id)):
				continue
			seen[next_id] = true
			queue.append(next_id)
			result.append(next_id)
	return result
