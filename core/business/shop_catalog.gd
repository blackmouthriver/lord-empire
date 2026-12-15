class_name ShopCatalog
extends RefCounted
## Lista de negocios que se pueden comprar (HU-37, HU-39), en el orden de config.

var _shops: Array[ShopSpec] = []
var _managers: Array[ManagerSpec] = []


## Arma el catálogo; deja fuera los negocios y gerentes (HU-38) inválidos o repetidos.
static func from_list(list: Array, managers: Array = []) -> ShopCatalog:
	var catalog: ShopCatalog = ShopCatalog.new()
	for item: Variant in list:
		var spec: ShopSpec = ShopSpec.from_dict(item if item is Dictionary else {})
		if spec != null and catalog.find(spec.id) == null:
			catalog._shops.append(spec)
	for item: Variant in managers:
		var manager: ManagerSpec = ManagerSpec.from_dict(item if item is Dictionary else {})
		if manager != null and catalog.find_manager(manager.id) == null:
			catalog._managers.append(manager)
	return catalog


## Suma del efecto effect (HU-39: "repair", "fuel"; HU-51: "orders", "dispatch",
## "reputation", "news") de los negocios comprados en state (id -> {level, ...}), con tope
## max_value.
func effect(state: Dictionary, effect_name: String, max_value: float) -> float:
	var total: float = 0.0
	for spec: ShopSpec in _shops:
		if state.has(spec.id):
			total += spec.effects.get(effect_name, 0.0)
	return clampf(total, 0.0, maxf(max_value, 0.0))


## Gerentes en orden (HU-38).
func managers() -> Array[ManagerSpec]:
	return _managers.duplicate()


## Gerente con ese id; null si no existe.
func find_manager(manager_id: String) -> ManagerSpec:
	for manager: ManagerSpec in _managers:
		if manager.id == manager_id:
			return manager
	return null


## Negocios en orden.
func shops() -> Array[ShopSpec]:
	return _shops.duplicate()


## Negocio con ese id; null si no existe.
func find(shop_id: String) -> ShopSpec:
	for spec: ShopSpec in _shops:
		if spec.id == shop_id:
			return spec
	return null


## true si state (id -> {level, price, manager, employees}) solo tiene negocios conocidos con
## datos válidos; el gerente es opcional, debe existir y no repetirse; los empleados (HU-50)
## son opcionales, de 0 a max_employees.
func is_valid_state(state: Dictionary, max_level: int, max_employees: int = 0) -> bool:
	var used: Dictionary = {}
	for key: Variant in state:
		if not _is_valid_manager(state[key], used):
			return false
		if not _is_valid_employees(state[key], max_employees):
			return false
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


func _is_valid_manager(entry: Variant, used: Dictionary) -> bool:
	if not entry is Dictionary:
		return false
	var manager: Variant = (entry as Dictionary).get("manager", "")
	if not manager is String:
		return false
	var manager_id: String = manager
	if manager_id.is_empty():
		return true
	if find_manager(manager_id) == null or used.has(manager_id):
		return false
	used[manager_id] = true
	return true


func _is_valid_employees(entry: Variant, max_employees: int) -> bool:
	var stored: Variant = (entry as Dictionary).get("employees", 0)
	if not (stored is int or stored is float) or float(stored) != floorf(float(stored)):
		return false
	return int(stored) >= 0 and int(stored) <= max_employees
