class_name HeadquartersRules
extends RefCounted
## Sede de la empresa (HU-49): crece de garaje a torre. Cada nivel cuesta dinero, pide un nivel
## del jugador y un número de conductores, y da más cupos de carros para la flotilla.

## Si se puede subir la sede al próximo nivel.
enum Check { OK, MAXED, NEEDS_LEVEL, NEEDS_DRIVERS, NO_MONEY }

var _name_keys: Array[String] = []
var _costs: Array[float] = []
var _min_levels: Array[int] = []
var _min_drivers: Array[int] = []
var _max_cars: Array[int] = []


## Arma las reglas desde la lista `[headquarters.levels]`; null si falta un dato o no tiene
## sentido (el primer nivel es el garaje, gratis; los cupos no bajan).
static func from_list(list: Array) -> HeadquartersRules:
	var rules: HeadquartersRules = HeadquartersRules.new()
	for item: Variant in list:
		if not item is Dictionary:
			return null
		var data: Dictionary = item
		var numbers: Dictionary[String, float] = SaveFields.numbers(
			data, ["cost", "min_level", "min_drivers", "max_cars"]
		)
		if numbers.is_empty() or not data.get("name_key") is String:
			return null
		rules._name_keys.append(data["name_key"])
		rules._costs.append(numbers["cost"])
		rules._min_levels.append(int(numbers["min_level"]))
		rules._min_drivers.append(int(numbers["min_drivers"]))
		rules._max_cars.append(int(numbers["max_cars"]))
	return rules if rules.is_valid() else null


## true si hay al menos un nivel, el primero es gratis y los cupos nunca bajan.
func is_valid() -> bool:
	if _costs.is_empty() or _costs[0] != 0.0:
		return false
	for index: int in _costs.size():
		if _costs[index] < 0.0 or _min_levels[index] < 0 or _min_drivers[index] < 0:
			return false
		if index > 0 and _max_cars[index] < _max_cars[index - 1]:
			return false
	return _max_cars[0] >= 1


## Cuántos niveles tiene la sede (garaje, oficina, edificio, torre).
func level_count() -> int:
	return _costs.size()


## Nivel válido más cercano a level (0 a level_count() - 1).
func clamp_level(level: int) -> int:
	return clampi(level, 0, level_count() - 1)


## Clave del texto con el nombre del nivel.
func name_key(level: int) -> String:
	return _name_keys[clamp_level(level)]


## Cupos de carros de la flotilla en ese nivel.
func max_cars(level: int) -> int:
	return _max_cars[clamp_level(level)]


## Precio de pasar de level al siguiente; 0 si ya está en el último.
func next_cost(level: int) -> float:
	return 0.0 if level + 1 >= level_count() else _costs[level + 1]


## Nivel del jugador que pide el siguiente nivel de la sede.
func next_min_level(level: int) -> int:
	return 0 if level + 1 >= level_count() else _min_levels[level + 1]


## Conductores que pide el siguiente nivel de la sede.
func next_min_drivers(level: int) -> int:
	return 0 if level + 1 >= level_count() else _min_drivers[level + 1]


## Si se puede subir de level con ese dinero, nivel del jugador y conductores contratados.
func check(level: int, money: float, player_level: int, drivers: int) -> Check:
	if level + 1 >= level_count():
		return Check.MAXED
	if player_level < next_min_level(level):
		return Check.NEEDS_LEVEL
	if drivers < next_min_drivers(level):
		return Check.NEEDS_DRIVERS
	if money < next_cost(level):
		return Check.NO_MONEY
	return Check.OK
