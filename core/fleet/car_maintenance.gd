class_name CarMaintenance
extends RefCounted
## Mantenimiento de los taxis de la flotilla (HU-53): piezas (motor, llantas, frenos) que se
## gastan con cada viaje. Una pieza gastada vuelve más lento el taxi ("speed") o sube el riesgo
## de que se dañe ("breakdown"). Un taxi dañado no trabaja hasta repararlo.
##
## Los desgastes van de 0 (nueva) a 1 (gastada) en un diccionario id de pieza -> desgaste.

const EFFECT_SPEED: String = "speed"
const EFFECT_BREAKDOWN: String = "breakdown"

var repair_cost: float = 0.0
## Riesgo de daño extra por viaje cuando alguna pieza está del todo gastada.
var worn_out_chance: float = 0.0
var _ids: Array[String] = []
var _name_keys: Array[String] = []
var _wear: Array[float] = []
var _cost: Array[float] = []
var _effect: Array[String] = []
## Cuánto pesa la pieza en su efecto con desgaste 1 (0,3 = 30 % más lento o 30 % de riesgo).
var _weight: Array[float] = []


## Arma las reglas desde `[fleet_maintenance]`; null si falta un dato o no tiene sentido.
static func from_dict(data: Dictionary) -> CarMaintenance:
	var rules: CarMaintenance = CarMaintenance.new()
	var numbers: Dictionary[String, float] = SaveFields.numbers(
		data, ["repair_cost", "worn_out_chance"]
	)
	var parts: Variant = data.get("parts")
	if numbers.is_empty() or not parts is Array:
		return null
	rules.repair_cost = numbers["repair_cost"]
	rules.worn_out_chance = numbers["worn_out_chance"]
	for item: Variant in parts:
		if not item is Dictionary or not rules._add_part(item):
			return null
	return rules if rules.is_valid() else null


func _add_part(data: Dictionary) -> bool:
	var numbers: Dictionary[String, float] = SaveFields.numbers(
		data, ["wear_per_trip", "cost", "weight"]
	)
	for key: String in ["id", "name_key", "effect"]:
		if not data.get(key) is String:
			return false
	if numbers.is_empty():
		return false
	_ids.append(data["id"])
	_name_keys.append(data["name_key"])
	_effect.append(data["effect"])
	_wear.append(numbers["wear_per_trip"])
	_cost.append(numbers["cost"])
	_weight.append(numbers["weight"])
	return true


## true si hay piezas con números que tienen sentido.
func is_valid() -> bool:
	if _ids.is_empty() or repair_cost < 0.0 or worn_out_chance < 0.0 or worn_out_chance > 1.0:
		return false
	for index: int in _ids.size():
		if _effect[index] not in [EFFECT_SPEED, EFFECT_BREAKDOWN]:
			return false
		if _wear[index] <= 0.0 or _cost[index] < 0.0 or _weight[index] < 0.0:
			return false
		if _weight[index] >= 1.0:
			return false
	return true


## Ids de las piezas en el orden de config.
func part_ids() -> Array[String]:
	return _ids.duplicate()


## Clave del texto con el nombre de la pieza; vacío si no existe.
func name_key(part_id: String) -> String:
	var index: int = _ids.find(part_id)
	return _name_keys[index] if index >= 0 else ""


## Precio de cambiar la pieza; 0 si no existe.
func part_cost(part_id: String) -> float:
	var index: int = _ids.find(part_id)
	return _cost[index] if index >= 0 else 0.0


## Taxi nuevo: todas las piezas sin desgaste.
func new_wears() -> Dictionary[String, float]:
	var result: Dictionary[String, float] = {}
	for part_id: String in _ids:
		result[part_id] = 0.0
	return result


## Desgastes después de un viaje; factor < 1 gasta menos (taller propio, HU-39).
func after_trip(wears: Dictionary[String, float], factor: float) -> Dictionary[String, float]:
	var result: Dictionary[String, float] = {}
	for index: int in _ids.size():
		var part_id: String = _ids[index]
		var worn: float = wears.get(part_id, 0.0) + _wear[index] * maxf(factor, 0.0)
		result[part_id] = clampf(worn, 0.0, 1.0)
	return result


## Factor de velocidad del taxi (1 = normal, 0,8 = 20 % más lento) por sus piezas gastadas.
func speed_factor(wears: Dictionary[String, float]) -> float:
	var loss: float = 0.0
	for index: int in _ids.size():
		if _effect[index] == EFFECT_SPEED:
			loss += _weight[index] * wears.get(_ids[index], 0.0)
	return clampf(1.0 - loss, 0.1, 1.0)


## Riesgo de que el taxi se dañe en el próximo viaje (0 a 1).
func breakdown_chance(wears: Dictionary[String, float]) -> float:
	var chance: float = 0.0
	for index: int in _ids.size():
		var worn: float = wears.get(_ids[index], 0.0)
		if _effect[index] == EFFECT_BREAKDOWN:
			chance += _weight[index] * worn
		if worn >= 1.0:
			chance += worn_out_chance
	return clampf(chance, 0.0, 1.0)


## true si los desgastes guardados tienen sentido (piezas conocidas, de 0 a 1).
func is_valid_wears(wears: Dictionary) -> bool:
	for key: Variant in wears:
		var value: Variant = wears[key]
		if not str(key) in _ids or not SaveFields.is_number(value):
			return false
		if float(value) < 0.0 or float(value) > 1.0:
			return false
	return true
