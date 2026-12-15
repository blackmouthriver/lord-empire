class_name HomeSpec
extends RefCounted
## Una vivienda del barrio (HU-21): dónde está, cuánto cuesta alquilarla y comprarla.

var id: String = ""
## Clave del texto con el nombre (los de las etapas: cuarto, apartamento, casa...).
var name_key: String = ""
## Intersección junto a la que está; se dibuja en la manzana de abajo a la derecha.
var node: int = 0
## Renta por día de juego; 0 = no se alquila.
var rent_per_day: float = 0.0
## Precio de compra; 0 = no se vende.
var buy_cost: float = 0.0


## Arma la vivienda desde config; null si falta un dato o no tiene sentido.
static func from_dict(data: Dictionary) -> HomeSpec:
	if not data.get("id") is String or not data.get("name_key") is String:
		return null
	for key: String in ["node", "rent_per_day", "buy_cost"]:
		if not (data.get(key) is float or data.get(key) is int):
			return null
	var home: HomeSpec = HomeSpec.new()
	home.id = data["id"]
	home.name_key = data["name_key"]
	var node_value: float = data["node"]
	home.node = int(node_value)
	home.rent_per_day = data["rent_per_day"]
	home.buy_cost = data["buy_cost"]
	return home if home.is_valid() else null


## true si tiene id, no hay negativos y se puede alquilar o comprar.
func is_valid() -> bool:
	if id.is_empty() or node < 0 or rent_per_day < 0.0 or buy_cost < 0.0:
		return false
	return is_for_rent() or is_for_sale()


## true si se puede alquilar.
func is_for_rent() -> bool:
	return rent_per_day > 0.0


## true si se puede comprar.
func is_for_sale() -> bool:
	return buy_cost > 0.0
