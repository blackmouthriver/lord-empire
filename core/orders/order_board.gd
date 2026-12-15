class_name OrderBoard
extends RefCounted
## Tablero de pedidos visibles: aparecen cada cierto tiempo, con tope, y vencen.
## Se guardan en un OrderQueue (heap) para tener siempre primero el de mayor prioridad.
##
## No lee el reloj: recibe el momento actual (now) en cada llamada.

var _generator: OrderGenerator
var _rules: OrderRules
var _orders: OrderQueue = OrderQueue.new()
var _next_spawn_at: float
var _next_id: int = 1
## Cambios del clima para los pedidos nuevos (HU-24).
var _conditions: OrderConditions = OrderConditions.new()


func _init(generator: OrderGenerator, rules: OrderRules, start_time: float) -> void:
	_generator = generator
	_rules = rules
	_next_spawn_at = start_time + rules.spawn_interval_s


## Si ya toca, crea un pedido y lo devuelve; null si no toca, si hay tope o si no hay viajes.
## Cuando toca y el tablero está lleno, ese turno se pierde y se espera el siguiente.
func try_spawn(now: float) -> Order:
	if now < _next_spawn_at:
		return null
	_next_spawn_at = now + _rules.spawn_interval_s * _conditions.spawn_factor
	if _orders.size() >= _rules.max_visible:
		return null
	var order: Order = _generator.generate(_next_id, now)
	if order == null:
		return null
	_conditions.apply(order)
	_next_id += 1
	_orders.insert(order)
	return order


## Crea un pedido ya mismo, sin esperar el turno ni mirar el tope (para pedidos especiales,
## HU-28). null si no hay viajes posibles. No cambia el turno de los pedidos normales.
func spawn_extra(now: float) -> Order:
	var order: Order = _generator.generate(_next_id, now)
	if order == null:
		return null
	_next_id += 1
	_orders.insert(order)
	return order


## Cambia cómo salen los pedidos nuevos (clima). El turno ya agendado no cambia.
func set_conditions(conditions: OrderConditions) -> void:
	_conditions = conditions if conditions != null else OrderConditions.new()


## Quita los pedidos vencidos y los devuelve.
func expire(now: float) -> Array[Order]:
	var expired: Array[Order] = []
	for order: Order in _orders.all():
		if order.is_expired(now):
			expired.append(order)
	for order: Order in expired:
		_orders.remove(order.id)
	return expired


## Quita un pedido (por ejemplo, al aceptarlo o rechazarlo). false si no estaba.
func remove(order_id: int) -> bool:
	return _orders.remove(order_id)


## Busca un pedido visible por id; null si no está.
func find(order_id: int) -> Order:
	return _orders.find(order_id)


## Pedidos visibles, del de mayor prioridad (más pago) al de menor.
func visible_orders() -> Array[Order]:
	return _orders.sorted()


## Cantidad de pedidos visibles.
func visible_count() -> int:
	return _orders.size()
