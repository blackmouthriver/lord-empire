class_name CandidatePool
extends RefCounted
## Candidatos a conductor del día (HU-52): nombres sin repetir y nivel al azar según el peso
## de cada nivel (más novatos que expertos).


## Arma count candidatos con nombres de names y niveles según weights (uno por nivel).
static func generate(
	rng: RandomNumberGenerator, names: Array[String], weights: Array[float], count: int
) -> Array[DriverProfile]:
	var pool: Array[String] = names.duplicate()
	var result: Array[DriverProfile] = []
	for i: int in mini(count, pool.size()):
		var pick: int = rng.randi_range(0, pool.size() - 1)
		result.append(DriverProfile.new(pool[pick], pick_tier(rng, weights)))
		pool.remove_at(pick)
	return result


## Nivel al azar según los pesos; 0 si no hay pesos válidos.
static func pick_tier(rng: RandomNumberGenerator, weights: Array[float]) -> int:
	var total: float = 0.0
	for weight: float in weights:
		total += maxf(weight, 0.0)
	if total <= 0.0:
		return 0
	var roll: float = rng.randf_range(0.0, total)
	for index: int in weights.size():
		roll -= maxf(weights[index], 0.0)
		if roll < 0.0:
			return index
	return weights.size() - 1
