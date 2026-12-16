class_name DispatchCenter
extends RefCounted
## Central de despacho (HU-36): reparte los pedidos del tablero entre los conductores libres.
##
## Los pedidos van a un montículo por prioridad: primero el que más paga por cuadra y, entre
## parecidos, el que vence antes (urgency_weight pesa los segundos que le quedan). A cada pedido
## le toca el conductor libre más cercano que alcance a llevarlo dentro de su tiempo límite.
## La distancia es en cuadras de la cuadrícula (sin rutas), para que sea rápido.


## Asigna pedidos a conductores. driver_nodes son las esquinas de los conductores libres.
## Devuelve índice de conductor -> pedido. now es el momento actual del tablero.
static func assign(
	orders: Array[Order],
	driver_nodes: Array[int],
	graph: CityGraph,
	now: float,
	seconds_per_unit: float,
	urgency_weight: float
) -> Dictionary[int, Order]:
	var result: Dictionary[int, Order] = {}
	if driver_nodes.is_empty() or orders.is_empty():
		return result
	var heap: MinHeap = MinHeap.new()
	for order: Order in orders:
		heap.push(priority(order, now, urgency_weight), order)
	var free: Array[int] = []
	for index: int in driver_nodes.size():
		free.append(index)
	while not free.is_empty() and not heap.is_empty():
		var order: Order = heap.pop()
		var slot: int = _closest_in_time(order, free, driver_nodes, graph, seconds_per_unit)
		if slot == -1:
			continue
		result[free[slot]] = order
		free.remove_at(slot)
	return result


## Prioridad de un pedido en el montículo (menor sale primero): pago por cuadra en negativo
## más los segundos que le quedan × urgency_weight.
static func priority(order: Order, now: float, urgency_weight: float) -> float:
	var per_block: float = order.pay.to_float() / maxf(order.distance, 1.0)
	var remaining: float = maxf(order.expires_at - now, 0.0)
	return -per_block + remaining * maxf(urgency_weight, 0.0)


## Cuadras aproximadas entre dos cruces: distancia "de cuadra en cuadra" (en L) dividida por el
## largo de una cuadra, sin contar calles cerradas ni de un sentido.
static func grid_blocks(graph: CityGraph, from_node: int, to_node: int) -> int:
	var a: Vector2 = graph.node_position(from_node)
	var b: Vector2 = graph.node_position(to_node)
	return roundi((absf(a.x - b.x) + absf(a.y - b.y)) / graph.block_px)


## Posición en free del conductor más cercano que llega a tiempo; -1 si ninguno.
static func _closest_in_time(
	order: Order, free: Array[int], nodes: Array[int], graph: CityGraph, seconds_per_unit: float
) -> int:
	var best: int = -1
	var best_blocks: int = 0
	for slot: int in free.size():
		var blocks: int = grid_blocks(graph, nodes[free[slot]], order.origin)
		if (blocks + order.distance) * seconds_per_unit > order.time_limit_s:
			continue
		if best == -1 or blocks < best_blocks:
			best = slot
			best_blocks = blocks
	return best
