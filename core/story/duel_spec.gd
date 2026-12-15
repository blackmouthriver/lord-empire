class_name DuelSpec
extends RefCounted
## El duelo que cierra un capítulo (HU-30): cuántos viajes esperar para lanzarlo (y para
## reintentarlo si se pierde), cuánto más paga el pasajero VIP, el premio grande y las viñetas
## de la victoria.

var after_trips: int = 0
var pay_factor: float = 1.0
var reward: Reward = Reward.new()
var win_sequence: StorySequence = null


## Arma el duelo desde data/story/; null si los números o las viñetas están mal.
static func from_dict(data: Dictionary, max_panels: int) -> DuelSpec:
	var trips: Variant = data.get("after_trips")
	var factor: Variant = data.get("pay_factor")
	if not SaveFields.is_number(trips) or not SaveFields.is_number(factor):
		return null
	var trips_value: float = trips
	var factor_value: float = factor
	if trips_value < 0.0 or factor_value < 1.0:
		return null
	var spec: DuelSpec = DuelSpec.new()
	spec.after_trips = int(trips_value)
	spec.pay_factor = factor_value
	spec.reward = Reward.from_dict(data)
	spec.win_sequence = StorySequence.from_dict(data, max_panels)
	if spec.reward == null or spec.reward.is_empty() or spec.win_sequence == null:
		return null
	return spec
