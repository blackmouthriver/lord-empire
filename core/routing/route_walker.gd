class_name RouteWalker
extends RefCounted
## Recorre una ruta dibujada: dada la cantidad de costo avanzado, dice dónde está el taxi.
##
## Cada tramo entre dos puntos tiene su costo (peso de la calle), así una avenida barata
## se recorre más rápido que una calle normal del mismo largo.

var _points: PackedVector2Array
var _costs: Array[float] = []
var _cumulative: Array[float] = [0.0]


func _init(p_points: PackedVector2Array, p_costs: Array[float]) -> void:
	_points = p_points
	_costs = p_costs
	for cost: float in _costs:
		_cumulative.append(_cumulative.back() + cost)


## Costo total de la ruta.
func total_cost() -> float:
	return _cumulative.back()


## true si el avance ya llegó al final.
func is_finished(progress: float) -> bool:
	return progress >= total_cost()


## Costo acumulado desde el inicio hasta el punto point_index.
func cost_to_point(point_index: int) -> float:
	return _cumulative[point_index]


## Índice del tramo en el que está el taxi con ese avance.
func segment_index_at(progress: float) -> int:
	for i: int in _costs.size():
		if progress < _cumulative[i + 1]:
			return i
	return maxi(_costs.size() - 1, 0)


## Cuadras recorridas con ese avance (tramo entero + fracción del actual), sin importar el
## largo dibujado del tramo ni su costo: la gasolina se gasta por cuadra.
func blocks_at(progress: float) -> float:
	if _costs.is_empty() or progress <= 0.0:
		return 0.0
	if is_finished(progress):
		return float(_costs.size())
	var index: int = segment_index_at(progress)
	return index + (progress - _cumulative[index]) / _costs[index]


## Posición en el mundo con ese avance, interpolada dentro del tramo.
func position_at(progress: float) -> Vector2:
	if _costs.is_empty() or progress <= 0.0:
		return _points[0]
	if is_finished(progress):
		return _points[_points.size() - 1]
	var index: int = segment_index_at(progress)
	var ratio: float = (progress - _cumulative[index]) / _costs[index]
	return _points[index].lerp(_points[index + 1], ratio)


## Dirección del tramo actual (vector unitario); ZERO si la ruta es un solo punto.
func heading_at(progress: float) -> Vector2:
	if _costs.is_empty():
		return Vector2.ZERO
	var index: int = segment_index_at(progress)
	return (_points[index + 1] - _points[index]).normalized()


## Lo que falta de la ruta con ese avance: la posición actual y los puntos que siguen (HU-46).
func remaining_points(progress: float) -> PackedVector2Array:
	var result: PackedVector2Array = PackedVector2Array([position_at(progress)])
	if _costs.is_empty() or is_finished(progress):
		return result
	for i: int in range(segment_index_at(maxf(progress, 0.0)) + 1, _points.size()):
		result.append(_points[i])
	return result
