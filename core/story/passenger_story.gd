class_name PassengerStory
extends RefCounted
## Un pasajero recurrente (HU-28): quién es, desde qué nivel aparece y sus viajes especiales,
## cada uno con su diálogo y su premio.

var id: String = ""
var name_key: String = ""
var unlock_level: int = 1
## Clave del diálogo de cada viaje.
var step_texts: Array[String] = []
## Premio de cada viaje.
var step_rewards: Array[Reward] = []


## Arma el pasajero desde data/story/passengers.json; null si falta algo.
static func from_dict(data: Dictionary) -> PassengerStory:
	var steps: Variant = data.get("steps")
	var level: Variant = data.get("unlock_level")
	if not data.get("id") is String or not data.get("name_key") is String:
		return null
	if not steps is Array or not (level is int or level is float):
		return null
	var story: PassengerStory = PassengerStory.new()
	story.id = data["id"]
	story.name_key = data["name_key"]
	var level_value: float = level
	story.unlock_level = int(level_value)
	var list: Array = steps
	for item: Variant in list:
		if not item is Dictionary:
			return null
		var step: Dictionary = item
		if not step.get("line") is String:
			return null
		var reward: Reward = Reward.from_dict(step)
		if reward == null:
			return null
		story.step_texts.append(step["line"])
		story.step_rewards.append(reward)
	return story if story.is_valid() else null


## true si tiene id, nombre y al menos un viaje.
func is_valid() -> bool:
	return not id.is_empty() and not name_key.is_empty() and not step_texts.is_empty()


## Cantidad de viajes especiales.
func step_count() -> int:
	return step_texts.size()
