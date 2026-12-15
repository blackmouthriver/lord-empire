class_name DriverTiers
extends RefCounted
## Niveles de los conductores (HU-52): novato, con experiencia y experto. Cada nivel cambia el
## rendimiento, la velocidad y el salario; con viajes el conductor sube de nivel.

var _name_keys: Array[String] = []
var _efficiency: Array[float] = []
var _speed: Array[float] = []
var _salary: Array[float] = []
var _trips_to_next: Array[int] = []


## Arma los niveles desde `[driver.tiers]`; null si falta un dato o no tiene sentido.
static func from_list(list: Array) -> DriverTiers:
	var tiers: DriverTiers = DriverTiers.new()
	for item: Variant in list:
		if not item is Dictionary:
			return null
		var data: Dictionary = item
		var numbers: Dictionary[String, float] = SaveFields.numbers(
			data, ["efficiency", "speed", "salary", "trips_to_next"]
		)
		if numbers.is_empty() or not data.get("name_key") is String:
			return null
		tiers._name_keys.append(data["name_key"])
		tiers._efficiency.append(numbers["efficiency"])
		tiers._speed.append(numbers["speed"])
		tiers._salary.append(numbers["salary"])
		tiers._trips_to_next.append(int(numbers["trips_to_next"]))
	return tiers if tiers.is_valid() else null


## true si hay al menos un nivel, la velocidad no frena del todo y el salario es positivo.
func is_valid() -> bool:
	if _name_keys.is_empty():
		return false
	for index: int in _name_keys.size():
		if _speed[index] <= -1.0 or _salary[index] <= 0.0 or _trips_to_next[index] < 0:
			return false
		if _efficiency[index] <= -1.0 or _efficiency[index] >= 1.0:
			return false
	return true


## Cuántos niveles hay.
func count() -> int:
	return _name_keys.size()


## Nivel válido más cercano a tier.
func clamp_tier(tier: int) -> int:
	return clampi(tier, 0, count() - 1)


## Clave del texto con el nombre del nivel.
func name_key(tier: int) -> String:
	return _name_keys[clamp_tier(tier)]


## Cuánto suma al rendimiento del conductor (-0,1 = 10 puntos menos).
func efficiency(tier: int) -> float:
	return _efficiency[clamp_tier(tier)]


## Cuánto más rápido maneja (0,1 = 10 % más; negativo = más lento).
func speed(tier: int) -> float:
	return _speed[clamp_tier(tier)]


## Factor del salario base (0,6 = 60 % del salario).
func salary_factor(tier: int) -> float:
	return _salary[clamp_tier(tier)]


## Viajes para pasar del nivel tier al siguiente; 0 en el último.
func trips_to_next(tier: int) -> int:
	return 0 if clamp_tier(tier) >= count() - 1 else _trips_to_next[clamp_tier(tier)]


## Nivel que le toca a un conductor de tier con trips viajes en ese nivel: sube uno si ya
## hizo los viajes que pide.
func promoted(tier: int, trips: int) -> int:
	var current: int = clamp_tier(tier)
	var needed: int = trips_to_next(current)
	return current + 1 if needed > 0 and trips >= needed else current
