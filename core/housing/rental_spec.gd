class_name RentalSpec
extends RefCounted
## Una propiedad del mapa que se puede comprar para arrendar (HU-40), desde [properties.list].

var id: String = ""
var name_key: String = ""
var node: int = 0
var cost: float = 0.0
var rent_per_day: float = 0.0
var services_per_day: float = 0.0


## Lee una propiedad; null si falta algo o tiene números negativos.
static func from_dict(data: Dictionary) -> RentalSpec:
	var numbers: Dictionary[String, float] = SaveFields.numbers(
		data, ["node", "cost", "rent_per_day", "services_per_day"]
	)
	var texts_ok: bool = data.get("id") is String and data.get("name_key") is String
	if numbers.is_empty() or not texts_ok:
		return null
	for key: String in numbers:
		if numbers[key] < 0.0:
			return null
	var spec: RentalSpec = RentalSpec.new()
	spec.id = data["id"]
	spec.name_key = data["name_key"]
	spec.node = int(numbers["node"])
	spec.cost = numbers["cost"]
	spec.rent_per_day = numbers["rent_per_day"]
	spec.services_per_day = numbers["services_per_day"]
	return spec


## Todas las propiedades de la lista; vacía si alguna está mal formada.
static func list_from(raw: Variant) -> Array[RentalSpec]:
	var result: Array[RentalSpec] = []
	if not raw is Array:
		return result
	for entry: Variant in raw:
		var spec: RentalSpec = RentalSpec.from_dict(entry) if entry is Dictionary else null
		if spec == null:
			return [] as Array[RentalSpec]
		result.append(spec)
	return result
