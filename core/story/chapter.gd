class_name Chapter
extends RefCounted
## Un capítulo de la historia (HU-29): se abre en un nivel y avanza por momentos (viñetas con
## caída o premio) según los viajes del jugador. La caída nunca quita más de max_loss_fraction
## del dinero que tiene.

var id: String = ""
var title_key: String = ""
var unlock_level: int = 1
var beats: Array[ChapterBeat] = []
## Duelo que cierra el capítulo después del último momento; null si no tiene.
var duel: DuelSpec = null


## Arma el capítulo desde data/story/; null si falta algo o algún momento está mal.
static func from_dict(data: Dictionary, max_panels: int) -> Chapter:
	var chapter_id: Variant = data.get("id")
	var title: Variant = data.get("title_key")
	var level: Variant = data.get("unlock_level")
	var list: Variant = data.get("beats")
	if not chapter_id is String or not title is String or not SaveFields.is_number(level):
		return null
	if not list is Array or (list as Array).is_empty():
		return null
	var chapter: Chapter = Chapter.new()
	chapter.id = chapter_id
	chapter.title_key = title
	var level_value: float = level
	chapter.unlock_level = maxi(int(level_value), 1)
	for item: Variant in list:
		var beat: ChapterBeat = (
			ChapterBeat.from_dict(item, max_panels) if item is Dictionary else null
		)
		if beat == null:
			return null
		chapter.beats.append(beat)
	var duel_data: Variant = data.get("duel")
	if duel_data is Dictionary:
		chapter.duel = DuelSpec.from_dict(duel_data, max_panels)
		if chapter.duel == null:
			return null
	return chapter


## Dinero que quita una caída: la parte del momento, sin pasar de max_fraction de lo que tiene.
static func loss(money: float, fraction: float, max_fraction: float) -> float:
	var part: float = clampf(fraction, 0.0, clampf(max_fraction, 0.0, 1.0))
	return floorf(maxf(money, 0.0) * part)


## Cuántos momentos tiene.
func size() -> int:
	return beats.size()


## true si después de los momentos falta ganar el duelo (index es el que sigue al último).
func is_duel_pending(index: int) -> bool:
	return duel != null and index == beats.size()


## true si el momento index toca ya: existe, el nivel alcanza y pasaron sus viajes.
func is_due(index: int, trips_since: int, level: int) -> bool:
	if index < 0 or index >= beats.size() or level < unlock_level:
		return false
	return trips_since >= beats[index].after_trips
