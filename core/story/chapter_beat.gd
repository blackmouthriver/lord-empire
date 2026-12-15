class_name ChapterBeat
extends RefCounted
## Un momento de un capítulo de la historia (HU-29): sus viñetas, cuántos viajes deben pasar
## desde el momento anterior y su efecto (una caída que quita una parte del dinero o un premio).

## Viajes del jugador que deben pasar desde el momento anterior.
var after_trips: int = 0
var sequence: StorySequence = null
## Parte del dinero que se pierde (0 = no es una caída).
var loss_fraction: float = 0.0
var reward: Reward = Reward.new()
## Qué pasa en el juego además de las viñetas (por ejemplo "bakery_open"); vacío si nada. Lo
## interpreta el gestor dueño de esa parte del juego.
var action: String = ""


## Arma el momento desde data/story/; null si faltan las viñetas o los números están mal.
static func from_dict(data: Dictionary, max_panels: int) -> ChapterBeat:
	var trips: Variant = data.get("after_trips", 0)
	var loss: Variant = data.get("loss_fraction", 0.0)
	if not SaveFields.is_number(trips) or not SaveFields.is_number(loss):
		return null
	var beat: ChapterBeat = ChapterBeat.new()
	var trips_value: float = trips
	var loss_value: float = loss
	if trips_value < 0.0 or loss_value < 0.0 or loss_value > 1.0:
		return null
	beat.after_trips = int(trips_value)
	beat.loss_fraction = loss_value
	var action: Variant = data.get("action", "")
	if not action is String:
		return null
	beat.action = action
	beat.sequence = StorySequence.from_dict(data, max_panels)
	beat.reward = Reward.from_dict(data)
	if beat.sequence == null or beat.reward == null:
		return null
	return beat


## true si es una caída (quita dinero).
func is_fall() -> bool:
	return loss_fraction > 0.0
