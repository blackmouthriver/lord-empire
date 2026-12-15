class_name OrderQueue
extends RefCounted
## Heap (montículo binario máximo) de pedidos: devuelve primero el de mayor prioridad.
##
## Prioridad: mayor pago primero; si pagan igual, el que vence antes.

var _heap: Array[Order] = []


## Cantidad de pedidos.
func size() -> int:
	return _heap.size()


## true si no hay pedidos.
func is_empty() -> bool:
	return _heap.is_empty()


## Agrega un pedido.
func insert(order: Order) -> void:
	_heap.append(order)
	_sift_up(_heap.size() - 1)


## Pedido de mayor prioridad sin sacarlo; null si está vacío.
func peek() -> Order:
	return null if is_empty() else _heap[0]


## Saca y devuelve el pedido de mayor prioridad; null si está vacío.
func pop() -> Order:
	if is_empty():
		return null
	var top: Order = _heap[0]
	_remove_at(0)
	return top


## Quita un pedido por id. false si no estaba.
func remove(order_id: int) -> bool:
	for i: int in _heap.size():
		if _heap[i].id == order_id:
			_remove_at(i)
			return true
	return false


## Busca un pedido por id; null si no está.
func find(order_id: int) -> Order:
	for order: Order in _heap:
		if order.id == order_id:
			return order
	return null


## Todos los pedidos, sin orden garantizado.
func all() -> Array[Order]:
	return _heap.duplicate()


## Todos los pedidos de mayor a menor prioridad, sin vaciar la cola.
func sorted() -> Array[Order]:
	var result: Array[Order] = _heap.duplicate()
	result.sort_custom(_comes_first)
	return result


func _remove_at(index: int) -> void:
	var last: int = _heap.size() - 1
	_swap(index, last)
	_heap.pop_back()
	if index < _heap.size():
		_sift_up(index)
		_sift_down(index)


func _comes_first(a: Order, b: Order) -> bool:
	var by_pay: int = a.pay.compare(b.pay)
	if by_pay != 0:
		return by_pay > 0
	return a.expires_at < b.expires_at


func _sift_up(index: int) -> void:
	var child: int = index
	while child > 0:
		var parent: int = (child - 1) >> 1
		if not _comes_first(_heap[child], _heap[parent]):
			return
		_swap(parent, child)
		child = parent


func _sift_down(index: int) -> void:
	var parent: int = index
	var count: int = _heap.size()
	while true:
		var best: int = parent
		for child: int in [parent * 2 + 1, parent * 2 + 2]:
			if child < count and _comes_first(_heap[child], _heap[best]):
				best = child
		if best == parent:
			return
		_swap(parent, best)
		parent = best


func _swap(a: int, b: int) -> void:
	var order: Order = _heap[a]
	_heap[a] = _heap[b]
	_heap[b] = order
