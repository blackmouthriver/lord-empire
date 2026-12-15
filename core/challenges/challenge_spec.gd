class_name ChallengeSpec
extends RefCounted
## Un tipo de reto diario (HU-26) desde config: qué cuenta, cuánto pide y qué da.

## Qué cuenta el reto.
enum Kind { TRIPS, RAIN_TRIPS, ON_TIME_TRIPS, EARN, BEAT_RIVAL, DRIVER_TRIPS }

const KIND_NAMES: Dictionary = {
	"trips": Kind.TRIPS,
	"rain_trips": Kind.RAIN_TRIPS,
	"on_time_trips": Kind.ON_TIME_TRIPS,
	"earn": Kind.EARN,
	"beat_rival": Kind.BEAT_RIVAL,
	"driver_trips": Kind.DRIVER_TRIPS,
}

var id: String = ""
var kind: Kind = Kind.TRIPS
## Clave del texto; lleva %d con la meta.
var text_key: String = ""
## La meta se elige entre estos dos valores.
var target_min: int = 1
var target_max: int = 1
var reward: Reward = Reward.new()


## Arma el reto desde config; null si falta un dato o no tiene sentido.
static func from_dict(data: Dictionary) -> ChallengeSpec:
	var kind_name: Variant = data.get("kind")
	if not data.get("id") is String or not data.get("text_key") is String:
		return null
	if not kind_name is String or not KIND_NAMES.has(kind_name):
		return null
	for key: String in ["target_min", "target_max"]:
		if not (data.get(key) is float or data.get(key) is int):
			return null
	var spec: ChallengeSpec = ChallengeSpec.new()
	spec.id = data["id"]
	spec.kind = KIND_NAMES[kind_name]
	spec.text_key = data["text_key"]
	var low: float = data["target_min"]
	var high: float = data["target_max"]
	spec.target_min = int(low)
	spec.target_max = int(high)
	spec.reward = Reward.from_dict(data)
	return spec if spec.is_valid() else null


## true si tiene id, meta positiva y un premio.
func is_valid() -> bool:
	if id.is_empty() or reward == null or reward.is_empty():
		return false
	return target_min > 0 and target_max >= target_min
