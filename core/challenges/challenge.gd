class_name Challenge
extends RefCounted
## Un reto del día (HU-26): su tipo, la meta elegida, cuánto lleva y si ya se cobró.

var spec: ChallengeSpec
var target: int
var progress: int = 0
var claimed: bool = false


func _init(p_spec: ChallengeSpec, p_target: int) -> void:
	spec = p_spec
	target = maxi(p_target, 1)


## true si llegó a la meta.
func is_done() -> bool:
	return progress >= target


## Suma amount al avance (sin pasar de la meta). false si no cambió.
func add(amount: int) -> bool:
	return set_at_least(progress + amount)


## Sube el avance a value si es mayor (para retos como "ventaja sobre el rival"). Nunca baja.
## false si no cambió.
func set_at_least(value: int) -> bool:
	var next: int = clampi(value, progress, target)
	if next == progress:
		return false
	progress = next
	return true


## Para guardar.
func to_dict() -> Dictionary:
	return {"id": spec.id, "target": target, "progress": progress, "claimed": claimed}
