class_name DriverProfile
extends RefCounted
## Quién es un conductor (HU-52): nombre, nivel y viajes hechos en ese nivel.

var name: String = ""
var tier: int = 0
## Viajes desde que llegó a su nivel actual.
var trips: int = 0


func _init(p_name: String = "", p_tier: int = 0, p_trips: int = 0) -> void:
	name = p_name
	tier = p_tier
	trips = p_trips


## Copia independiente.
func copy() -> DriverProfile:
	return DriverProfile.new(name, tier, trips)


## Diccionario para guardar.
func to_dict() -> Dictionary:
	return {"name": name, "tier": tier, "trips": trips}


## Lee un perfil guardado; null si está mal formado.
static func from_dict(data: Dictionary) -> DriverProfile:
	var numbers: Dictionary[String, float] = SaveFields.numbers(data, ["tier", "trips"])
	if numbers.is_empty() or not data.get("name") is String:
		return null
	if numbers["tier"] < 0.0 or numbers["trips"] < 0.0:
		return null
	return DriverProfile.new(data["name"], int(numbers["tier"]), int(numbers["trips"]))
