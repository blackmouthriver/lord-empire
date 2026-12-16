class_name Street
extends RefCounted
## Una calle entre dos cruces vecinos de la ciudad.
##
## Si one_way es true, solo se puede recorrer de from_id a to_id. points es su forma en el mapa,
## de from_id a to_id; kind es su clase (motorway, trunk, primary, secondary, tertiary).

var from_id: int
var to_id: int
var weight: float
var one_way: bool
var kind: String = ""
var name: String = ""
var points: PackedVector2Array = PackedVector2Array()
var _length: float = -1.0


func _init(p_from_id: int, p_to_id: int, p_weight: float, p_one_way: bool) -> void:
	from_id = p_from_id
	to_id = p_to_id
	weight = p_weight
	one_way = p_one_way


## Forma de la calle recorrida desde from_node (al revés si se va de to_id a from_id).
func points_from(from_node: int) -> PackedVector2Array:
	if from_node == from_id:
		return points
	var reversed: PackedVector2Array = points.duplicate()
	reversed.reverse()
	return reversed


## Largo de la calle en el mapa (píxeles). Se calcula una vez: la forma no cambia.
func length() -> float:
	if _length < 0.0:
		_length = 0.0
		for i: int in range(1, points.size()):
			_length += points[i - 1].distance_to(points[i])
	return _length


## true si es una avenida rápida (autopista, vía rápida o avenida principal).
func is_avenue() -> bool:
	return kind in ["motorway", "trunk", "primary"]
