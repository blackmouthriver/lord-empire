class_name OrderBoard
extends RefCounted
## Tablero de pedidos visibles: aparecen cada cierto tiempo, con tope, y vencen.
##
## No lee el reloj: recibe el momento actual (now) en cada llamada.

var _generator: OrderGenerator
var _rules: OrderRules
var _orders: Array[Order] = []
var _next_spawn_at: float
var _next_id: int = 1


func _init(generator: OrderGenerator, rules: OrderRules, start_time: float) -> void:
	_generator = generator
	_rules = rules
	_next_spawn_at = start_time + rules.spawn_interval_s


## Si ya toca, crea un pedido y lo devuelve; null si no toca, si hay tope o si no hay viajes.
## Cuando toca y el tablero está lleno, ese turno se pierde y se espera el siguiente.
func try_spawn(now: float) -> Order:
	if now < _next_spawn_at:
		return null
	_next_spawn_at = now + _rules.spawn_interval_s
	if _orders.size() >= _rules.max_visible:
		return null
	var order: Order = _generator.generate(_next_id, now)
	if order == null:
		return null
	_next_id += 1
	_orders.append(order)
	return order


## Quita los pedidos vencidos y los devuelve.
func expire(now: float) -> Array[Order]:
	var expired: Array[Order] = []
	for order: Order in _orders:
		if order.is_expired(now):
			expired.append(order)
	for order: Order in expired:
		_orders.erase(order)
	return expired


## Quita un pedido (por ejemplo, al aceptarlo o rechazarlo). false si no estaba.
func remove(order_id: int) -> bool:
	var order: Order = find(order_id)
	if order == null:
		return false
	_orders.erase(order)
	return true


## Busca un pedido visible por id; null si no está.
func find(order_id: int) -> Order:
	for order: Order in _orders:
		if order.id == order_id:
			return order
	return null


## Pedidos visibles, del más viejo al más nuevo.
func visible_orders() -> Array[Order]:
	return _orders.duplicate()


## Cantidad de pedidos visibles.
func visible_count() -> int:
	return _orders.size()
