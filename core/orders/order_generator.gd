class_name OrderGenerator
extends RefCounted
## Crea pedidos al azar (con RandomNumberGenerator recibido) sobre el grafo del barrio.
##
## Garantiza que origen y destino sean distintos y que exista ruta entre ellos.

var _graph: CityGraph
var _rules: OrderRules
var _rng: RandomNumberGenerator


func _init(graph: CityGraph, rules: OrderRules, rng: RandomNumberGenerator) -> void:
	_graph = graph
	_rules = rules
	_rng = rng


## Crea un pedido con ese id en el momento now; null si el grafo no tiene ningún viaje posible.
func generate(order_id: int, now: float) -> Order:
	var origins: Array[int] = _graph.node_ids()
	while not origins.is_empty():
		var origin: int = origins.pop_at(_rng.randi_range(0, origins.size() - 1))
		var destinations: Array[int] = _reachable_from(origin)
		if destinations.is_empty():
			continue
		var destination: int = destinations[_rng.randi_range(0, destinations.size() - 1)]
		var route: Route = Dijkstra.find_route(_graph, origin, destination)
		return _build(order_id, route, now)
	return null


func _build(order_id: int, route: Route, now: float) -> Order:
	var distance: int = route.nodes.size() - 1
	var order: Order = Order.new(order_id, route.nodes[0], route.nodes[distance], distance)
	order.pay = _rules.pay_for(distance)
	order.time_limit_s = _rules.time_limit_for(distance)
	order.created_at = now
	order.expires_at = now + _rules.expire_s
	return order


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
