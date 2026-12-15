class_name PassengerBook
extends RefCounted
## Todos los pasajeros recurrentes (HU-28) y a quién le toca el próximo viaje especial.
## El avance es un diccionario id -> viajes especiales ya hechos.

var _stories: Array[PassengerStory] = []


## Arma el libro desde una lista; null si alguno está mal.
static func from_list(list: Array) -> PassengerBook:
	var book: PassengerBook = PassengerBook.new()
	for item: Variant in list:
		if not item is Dictionary:
			return null
		var story: PassengerStory = PassengerStory.from_dict(item)
		if story == null:
			return null
		book._stories.append(story)
	return book


## Busca un pasajero por id; null si no existe.
func find(id: String) -> PassengerStory:
	for story: PassengerStory in _stories:
		if story.id == id:
			return story
	return null


## Viajes hechos del pasajero id según progress (entre 0 y su total).
static func done(progress: Dictionary, story: PassengerStory) -> int:
	var value: Variant = progress.get(story.id, 0)
	var count: int = int(value) if (value is int or value is float) else 0
	return clampi(count, 0, story.step_count())


## Primer pasajero con historia sin terminar que ya aparece en level; null si no hay.
func next_due(progress: Dictionary, level: int) -> PassengerStory:
	for story: PassengerStory in _stories:
		if level >= story.unlock_level and done(progress, story) < story.step_count():
			return story
	return null


## true si progress solo tiene pasajeros conocidos y avances posibles (para el guardado).
func is_valid_progress(progress: Dictionary) -> bool:
	for key: Variant in progress:
		var story: PassengerStory = find(str(key))
		var value: Variant = progress[key]
		if story == null or not (value is int or value is float):
			return false
		var count: float = value
		if count < 0.0 or count > story.step_count():
			return false
	return true
