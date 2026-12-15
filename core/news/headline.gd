class_name Headline
extends RefCounted
## Un titular del noticiero (HU-27): clave del texto y sus datos (%s, %d).

var key: String
var args: Array


func _init(p_key: String, p_args: Array = []) -> void:
	key = p_key
	args = p_args.duplicate()


## true si dice lo mismo que other.
func same_as(other: Headline) -> bool:
	return other != null and key == other.key and args == other.args
