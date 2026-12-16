class_name AchievementRules
extends RefCounted
## Logros permanentes y cofres de etapa (HU-67). Cada logro mira un contador (viajes, viajes con
## lluvia, dinero máximo, barrios dominados…) y se cumple al llegar a su meta; da dinero,
## lingotes y puntos del pase. Al pasar de etapa se entrega un cofre con premio fijo y visible
## (nunca al azar).


## Un logro: contador que mira, meta, premio y puntos del pase.
class Spec:
	extends RefCounted
	var id: String = ""
	var name_key: String = ""
	var stat: String = ""
	var goal: float = 0.0
	var reward: Reward = Reward.new()
	var pass_points: int = 0


var _specs: Array[Spec] = []
var _chests: Array[Reward] = []


## Arma las reglas desde la sección achievements de config; null si algún dato está mal.
static func from_dict(data: Dictionary) -> AchievementRules:
	var rules: AchievementRules = AchievementRules.new()
	var list: Array = data.get("list", [])
	for raw: Variant in list:
		var spec: Spec = _spec_from(raw)
		if spec == null:
			return null
		rules._specs.append(spec)
	var chests: Array = data.get("stage_chests", [])
	for raw: Variant in chests:
		var chest: Reward = Reward.from_dict(raw) if raw is Dictionary else null
		if chest == null:
			return null
		rules._chests.append(chest)
	return rules


## Logros en el orden de config.
func specs() -> Array[Spec]:
	return _specs


## Logro con ese id; null si no existe.
func find(id: String) -> Spec:
	for spec: Spec in _specs:
		if spec.id == id:
			return spec
	return null


## Logros que se cumplen con los contadores stats y que todavía no están en done.
func newly_done(stats: Dictionary, done: Array[String]) -> Array[Spec]:
	var result: Array[Spec] = []
	for spec: Spec in _specs:
		if not done.has(spec.id) and float(stats.get(spec.stat, 0.0)) >= spec.goal:
			result.append(spec)
	return result


## Cofre de la etapa stage (la etapa a la que se llega); null si esa etapa no tiene cofre.
func stage_chest(stage: int) -> Reward:
	return _chests[stage] if stage >= 0 and stage < _chests.size() else null


static func _spec_from(raw: Variant) -> Spec:
	if not raw is Dictionary:
		return null
	var data: Dictionary = raw
	var spec: Spec = Spec.new()
	spec.id = str(data.get("id", ""))
	spec.name_key = str(data.get("name_key", ""))
	spec.stat = str(data.get("stat", ""))
	spec.goal = float(data.get("goal", 0.0))
	spec.pass_points = maxi(int(data.get("pass_points", 0)), 0)
	var reward: Reward = Reward.from_dict(data.get("reward", {}))
	if spec.id.is_empty() or spec.stat.is_empty() or spec.goal <= 0.0 or reward == null:
		return null
	spec.reward = reward
	return spec
