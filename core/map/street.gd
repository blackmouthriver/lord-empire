class_name Street
extends RefCounted
## Una calle entre dos intersecciones vecinas del barrio.
##
## Si one_way es true, solo se puede recorrer de from_id a to_id.

var from_id: int
var to_id: int
var weight: float
var one_way: bool


func _init(p_from_id: int, p_to_id: int, p_weight: float, p_one_way: bool) -> void:
	from_id = p_from_id
	to_id = p_to_id
	weight = p_weight
	one_way = p_one_way
