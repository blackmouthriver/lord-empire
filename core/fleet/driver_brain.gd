class_name DriverBrain
extends RefCounted
## Cómo decide un conductor qué pedido tomar: el que deja más ganancia neta (pago menos
## gasolina) por tiempo de manejo. Es la misma regla que usarán los rivales de IA.


## Mejor pedido desde from_node, o null si ninguno conviene o no hay ruta.
## fuel_cost_per_block: dinero de gasolina por cuadra (litros por cuadra × precio).
## router (opcional): Callable(desde, hasta) -> Route que reemplaza a Dijkstra, por ejemplo
## una caché de rutas para simular muchos días rápido.
static func choose(
	orders: Array[Order],
	from_node: int,
	graph: CityGraph,
	fuel_cost_per_block: float,
	router: Callable = Callable()
) -> DriverPick:
	var best: DriverPick = null
	for order: Order in orders:
		var pick: DriverPick = evaluate(order, from_node, graph, fuel_cost_per_block, router)
		if pick == null or pick.score <= 0.0:
			continue
		if best == null or _is_better(pick, best):
			best = pick
	return best


## Evalúa un pedido; null si no hay ruta para recogerlo o para llevarlo.
static func evaluate(
	order: Order,
	from_node: int,
	graph: CityGraph,
	fuel_cost_per_block: float,
	router: Callable = Callable()
) -> DriverPick:
	var pickup: Route = _route(graph, router, from_node, order.origin)
	var trip: Route = _route(graph, router, order.origin, order.destination)
	if not pickup.is_found() or not trip.is_found():
		return null
	var pick: DriverPick = DriverPick.new(order, pickup, trip, 0.0)
	var net: float = order.pay.to_float() - fuel_cost_per_block * pick.total_blocks(graph)
	pick.score = net / maxf(pick.total_cost(), 1.0)
	return pick


static func _route(graph: CityGraph, router: Callable, from_node: int, to_node: int) -> Route:
	if router.is_valid():
		return router.call(from_node, to_node)
	return Dijkstra.find_route(graph, from_node, to_node)


## Desempate estable: mayor puntaje y, si empatan, el pedido más viejo (id menor).
static func _is_better(candidate: DriverPick, current: DriverPick) -> bool:
	if not is_equal_approx(candidate.score, current.score):
		return candidate.score > current.score
	return candidate.order.id < current.order.id
