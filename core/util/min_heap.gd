class_name MinHeap
extends RefCounted
## Cola de prioridad (montículo binario mínimo): saca primero el valor de menor prioridad.
##
## Insertar y sacar cuestan O(log n). La usa Dijkstra y servirá para la cola de pedidos.

var _priorities: Array[float] = []
var _values: Array = []


## Cantidad de elementos.
func size() -> int:
	return _priorities.size()


## true si no hay elementos.
func is_empty() -> bool:
	return _priorities.is_empty()


## Agrega un valor con su prioridad.
func push(priority: float, value: Variant) -> void:
	_priorities.append(priority)
	_values.append(value)
	_sift_up(_priorities.size() - 1)


## Prioridad más baja sin sacarla; INF si está vacío.
func peek_priority() -> float:
	return INF if is_empty() else _priorities[0]


## Saca y devuelve el valor de menor prioridad; null si está vacío.
func pop() -> Variant:
	if is_empty():
		return null
	var top: Variant = _values[0]
	var last: int = _priorities.size() - 1
	_swap(0, last)
	_priorities.pop_back()
	_values.pop_back()
	if not is_empty():
		_sift_down(0)
	return top


func _sift_up(index: int) -> void:
	var child: int = index
	while child > 0:
		var parent: int = (child - 1) >> 1
		if _priorities[parent] <= _priorities[child]:
			return
		_swap(parent, child)
		child = parent


func _sift_down(index: int) -> void:
	var parent: int = index
	var count: int = _priorities.size()
	while true:
		var smallest: int = parent
		for child: int in [parent * 2 + 1, parent * 2 + 2]:
			if child < count and _priorities[child] < _priorities[smallest]:
				smallest = child
		if smallest == parent:
			return
		_swap(parent, smallest)
		parent = smallest


func _swap(a: int, b: int) -> void:
	var priority: float = _priorities[a]
	_priorities[a] = _priorities[b]
	_priorities[b] = priority
	var value: Variant = _values[a]
	_values[a] = _values[b]
	_values[b] = value
