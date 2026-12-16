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
## Quién va por cada pedido (HU-47): id del pedido -> empresas ("player", "rival"...).
var _claims: Dictionary[int, Array] = {}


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


## Los pedidos nuevos salen cerca del cruce node_id (el taxi del jugador, HU-74); -1 = en
## cualquier parte.
func set_focus(node_id: int) -> void:
	_generator.focus = node_id


## Cambia cómo salen los pedidos nuevos (clima). El turno ya agendado no cambia.
func set_conditions(conditions: OrderConditions) -> void:
	_conditions = conditions if conditions != null else OrderConditions.new()


## Quita los pedidos vencidos y los devuelve. Un pedido por el que alguien va (HU-47) dura
## además su tiempo límite, para que no desaparezca a mitad de camino.
func expire(now: float) -> Array[Order]:
	var expired: Array[Order] = []
	for order: Order in _orders.all():
		var grace: float = order.time_limit_s if _claims.has(order.id) else 0.0
		if order.is_expired(now - grace):
			expired.append(order)
	for order: Order in expired:
		remove(order.id)
	return expired


## Quita un pedido (por ejemplo, al recogerlo o rechazarlo). false si no estaba.
func remove(order_id: int) -> bool:
	_claims.erase(order_id)
	return _orders.remove(order_id)


## Anota que company va por el pedido (HU-47); el pedido sigue en el tablero hasta que
## alguien lo recoja. false si el pedido no está.
func claim(order_id: int, company: String) -> bool:
	if _orders.find(order_id) == null:
		return false
	var list: Array = _claims.get(order_id, [])
	if not list.has(company):
		list.append(company)
	_claims[order_id] = list
	return true


## Deja de ir por el pedido (por ejemplo, el viaje falló).
func release(order_id: int, company: String) -> void:
	if not _claims.has(order_id):
		return
	_claims[order_id].erase(company)
	if _claims[order_id].is_empty():
		_claims.erase(order_id)


## true si company ya va por ese pedido.
func is_claimed_by(order_id: int, company: String) -> bool:
	return _claims.has(order_id) and _claims[order_id].has(company)


## Empresas que van por el pedido.
func claimants(order_id: int) -> Array[String]:
	var result: Array[String] = []
	for company: Variant in _claims.get(order_id, []):
		result.append(str(company))
	return result


## true si van por el pedido dos empresas o más: está en disputa.
func is_contested(order_id: int) -> bool:
	return claimants(order_id).size() >= 2


## Busca un pedido visible por id; null si no está.
func find(order_id: int) -> Order:
	return _orders.find(order_id)


## Pedidos visibles, del de mayor prioridad (más pago) al de menor.
func visible_orders() -> Array[Order]:
	return _orders.sorted()


## Cantidad de pedidos visibles.
func visible_count() -> int:
	return _orders.size()
