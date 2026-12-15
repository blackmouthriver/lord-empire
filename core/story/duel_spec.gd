class_name DuelSpec
extends RefCounted
## El duelo que cierra un capítulo: carrera por el pasajero VIP (HU-30) o guerra de precios
## (HU-33). Cuántos viajes esperar para lanzarlo (y para reintentarlo si se pierde), cuánto más
## paga el VIP, cuántos días de juego dura la guerra, el premio grande y las viñetas de la
## victoria.

enum Kind { VIP_RACE, PRICE_WAR }

const KIND_NAMES: Dictionary[String, Kind] = {
	"vip_race": Kind.VIP_RACE,
	"price_war": Kind.PRICE_WAR,
}

var kind: Kind = Kind.VIP_RACE
var after_trips: int = 0
var pay_factor: float = 1.0
## Días de juego que dura la guerra de precios (0 en la carrera).
var duration_days: float = 0.0
var reward: Reward = Reward.new()
var win_sequence: StorySequence = null


## Arma el duelo desde data/story/; null si los números o las viñetas están mal.
static func from_dict(data: Dictionary, max_panels: int) -> DuelSpec:
	var numbers: Dictionary[String, float] = SaveFields.numbers(
		_with_defaults(data), ["after_trips", "pay_factor", "duration_days"]
	)
	var kind_name: Variant = data.get("kind", "vip_race")
	if numbers.is_empty() or not kind_name is String or not KIND_NAMES.has(kind_name):
		return null
	var spec: DuelSpec = DuelSpec.new()
	spec.kind = KIND_NAMES[kind_name]
	spec.after_trips = int(numbers["after_trips"])
	spec.pay_factor = numbers["pay_factor"]
	spec.duration_days = numbers["duration_days"]
	if not spec._numbers_ok():
		return null
	spec.reward = Reward.from_dict(data)
	spec.win_sequence = StorySequence.from_dict(data, max_panels)
	if spec.reward == null or spec.reward.is_empty() or spec.win_sequence == null:
		return null
	return spec


## Copia de data con los valores que pueden faltar (pay_factor y duration_days).
static func _with_defaults(data: Dictionary) -> Dictionary:
	var result: Dictionary = {"pay_factor": 1.0, "duration_days": 0.0}
	result.merge(data, true)
	return result


func _numbers_ok() -> bool:
	if after_trips < 0 or pay_factor < 1.0:
		return false
	return duration_days > 0.0 if kind == Kind.PRICE_WAR else true
