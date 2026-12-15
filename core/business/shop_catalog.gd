class_name ShopCatalog
extends RefCounted
## Lista de negocios que se pueden comprar (HU-37, HU-39), en el orden de config.

var _shops: Array[ShopSpec] = []


## Arma el catálogo; deja fuera los negocios inválidos o repetidos.
static func from_list(list: Array) -> ShopCatalog:
	var catalog: ShopCatalog = ShopCatalog.new()
	for item: Variant in list:
		var spec: ShopSpec = ShopSpec.from_dict(item if item is Dictionary else {})
		if spec != null and catalog.find(spec.id) == null:
			catalog._shops.append(spec)
	return catalog


## Negocios en orden.
func shops() -> Array[ShopSpec]:
	return _shops.duplicate()


## Negocio con ese id; null si no existe.
func find(shop_id: String) -> ShopSpec:
	for spec: ShopSpec in _shops:
		if spec.id == shop_id:
			return spec
	return null


## true si state (id -> {level, price}) solo tiene negocios conocidos con datos válidos.
func is_valid_state(state: Dictionary, max_level: int) -> bool:
	for key: Variant in state:
		var entry: Variant = state[key]
		if find(str(key)) == null or not entry is Dictionary:
			return false
		var level: Variant = (entry as Dictionary).get("level")
		var price: Variant = (entry as Dictionary).get("price")
		if not (level is int or level is float) or not (price is int or price is float):
			return false
		var ok: bool = (
			int(level) >= 1 and int(level) <= max_level and int(price) in ShopRules.Price.values()
		)
		if not ok or float(level) != floorf(float(level)):
			return false
	return true
