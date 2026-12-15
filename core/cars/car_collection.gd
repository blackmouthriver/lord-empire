class_name CarCollection
extends RefCounted
## Garaje de colección (HU-45): los 12 carros que se pueden tener, cómo se gana cada uno (un
## evento del juego, por ejemplo "rent:compact" o "duel:2") y las colecciones que dan premio al
## completarse.


## Un carro de la colección: su id, año, colección y el evento que lo da.
class Entry:
	extends RefCounted
	var id: String = ""
	var year: int = 0
	var set_id: String = ""
	var unlock: String = ""


var _entries: Array[Entry] = []
## id de colección -> {"money": float, "gold": int}
var _sets: Dictionary[String, Dictionary] = {}


## Arma la colección desde [collection]; null si falta algo o un carro apunta a una colección
## que no existe.
static func from_config(section: Dictionary) -> CarCollection:
	var collection: CarCollection = CarCollection.new()
	var sets: Variant = section.get("sets")
	var cars: Variant = section.get("cars")
	if not sets is Array or not cars is Array:
		return null
	for item: Variant in sets:
		if not item is Dictionary or not (item as Dictionary).get("id") is String:
			return null
		var data: Dictionary = item
		collection._sets[data["id"]] = {
			"money": maxf(float(data.get("money", 0.0)), 0.0),
			"gold": maxi(int(data.get("gold", 0)), 0),
		}
	for item: Variant in cars:
		var entry: Entry = _entry(item)
		if entry == null or not collection._sets.has(entry.set_id):
			return null
		collection._entries.append(entry)
	return collection


static func _entry(item: Variant) -> Entry:
	if not item is Dictionary:
		return null
	var data: Dictionary = item
	for key: String in ["id", "set", "unlock"]:
		if not data.get(key) is String or (data[key] as String).is_empty():
			return null
	var entry: Entry = Entry.new()
	entry.id = data["id"]
	entry.set_id = data["set"]
	entry.unlock = data["unlock"]
	entry.year = int(data.get("year", 0))
	return entry


## Todos los carros, en orden.
func entries() -> Array[Entry]:
	return _entries


## ids de las colecciones, en orden.
func set_ids() -> Array[String]:
	var result: Array[String] = []
	result.assign(_sets.keys())
	return result


## Premio de la colección set_id: {"money", "gold"}; vacío si no existe.
func set_reward(set_id: String) -> Dictionary:
	return _sets.get(set_id, {})


## true si id es un carro de la colección.
func has(id: String) -> bool:
	return ids_in("").has(id)


## ids de los carros de la colección set_id (todos si set_id está vacío).
func ids_in(set_id: String) -> Array[String]:
	var result: Array[String] = []
	for entry: Entry in _entries:
		if set_id.is_empty() or entry.set_id == set_id:
			result.append(entry.id)
	return result


## Carros que da el evento event y que todavía no están en owned.
func unlocked_by(event: String, owned: Array[String]) -> Array[String]:
	var result: Array[String] = []
	for entry: Entry in _entries:
		if entry.unlock == event and not owned.has(entry.id):
			result.append(entry.id)
	return result


## Colecciones completas con owned que todavía no están en done.
func completed_sets(owned: Array[String], done: Array[String]) -> Array[String]:
	var result: Array[String] = []
	for set_id: String in _sets:
		if done.has(set_id):
			continue
		var complete: bool = true
		for id: String in ids_in(set_id):
			complete = complete and owned.has(id)
		if complete:
			result.append(set_id)
	return result
