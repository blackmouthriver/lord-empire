class_name ChallengeCatalog
extends RefCounted
## Todos los tipos de reto (HU-26) y cómo se eligen los del día: con la semilla del día, así
## todos los jugadores ven los mismos retos ese día y no se pueden cambiar reiniciando el juego.

var _specs: Array[ChallengeSpec] = []


## Arma el catálogo desde una lista de config; null si alguno está mal o está vacía.
static func from_list(list: Array) -> ChallengeCatalog:
	var catalog: ChallengeCatalog = ChallengeCatalog.new()
	for item: Variant in list:
		if not item is Dictionary:
			return null
		var spec: ChallengeSpec = ChallengeSpec.from_dict(item)
		if spec == null:
			return null
		catalog._specs.append(spec)
	return catalog if not catalog._specs.is_empty() else null


## Busca un tipo de reto por id; null si no existe.
func find(id: String) -> ChallengeSpec:
	for spec: ChallengeSpec in _specs:
		if spec.id == id:
			return spec
	return null


## Cuántos tipos de reto hay.
func size() -> int:
	return _specs.size()


## Elige count retos distintos para el día day con la semilla seed. excluded: tipos que no se
## pueden hacer todavía (por ejemplo, retos de conductores sin conductores). target_factor
## agranda las metas de dinero con la etapa.
func pick(
	day: int, seed: int, count: int, excluded: Array[ChallengeSpec.Kind], target_factor: float
) -> Array[Challenge]:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([seed, day])
	var pool: Array[ChallengeSpec] = []
	for spec: ChallengeSpec in _specs:
		if not spec.kind in excluded:
			pool.append(spec)
	var result: Array[Challenge] = []
	while result.size() < count and not pool.is_empty():
		var spec: ChallengeSpec = pool.pop_at(rng.randi_range(0, pool.size() - 1))
		var target: int = rng.randi_range(spec.target_min, spec.target_max)
		if spec.kind == ChallengeSpec.Kind.EARN:
			target = int(roundf(target * maxf(target_factor, 1.0)))
		result.append(Challenge.new(spec, target))
	return result


## Rearma un reto guardado; null si el tipo ya no existe o los datos están mal.
func restore(data: Dictionary) -> Challenge:
	var id: Variant = data.get("id")
	var target: Variant = data.get("target")
	var progress: Variant = data.get("progress")
	var claimed: Variant = data.get("claimed")
	if not id is String or not (target is int or target is float):
		return null
	if not (progress is int or progress is float) or not claimed is bool:
		return null
	var spec: ChallengeSpec = find(id)
	if spec == null:
		return null
	var target_value: float = target
	var challenge: Challenge = Challenge.new(spec, int(target_value))
	var progress_value: float = progress
	challenge.set_at_least(int(progress_value))
	challenge.claimed = claimed and challenge.is_done()
	return challenge
