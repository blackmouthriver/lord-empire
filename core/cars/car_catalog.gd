class_name CarCatalog
extends RefCounted
## Agencia de alquiler: los modelos ordenados del más barato al más caro y las reglas para
## alquilar y pagar la renta (HU-18).

## Si se puede alquilar un modelo: OK, ya es el actual, falta dinero o hay deuda de renta.
enum RentCheck { OK, SAME_CAR, NO_MONEY, IN_DEBT, UNKNOWN }

const SECONDS_PER_MINUTE: float = 60.0

var _cars: Array[CarSpec] = []


## Arma la agencia desde la lista de config; los modelos mal formados se ignoran.
static func from_list(list: Array) -> CarCatalog:
	var catalog: CarCatalog = CarCatalog.new()
	for item: Variant in list:
		if not item is Dictionary:
			continue
		var data: Dictionary = item
		var spec: CarSpec = CarSpec.from_dict(data)
		if spec != null:
			catalog._cars.append(spec)
	catalog._cars.sort_custom(
		func(a: CarSpec, b: CarSpec) -> bool: return a.rent_per_minute < b.rent_per_minute
	)
	return catalog


## Modelos del más barato al más caro.
func cars() -> Array[CarSpec]:
	return _cars.duplicate()


## El más barato; null si la agencia está vacía.
func cheapest() -> CarSpec:
	return null if _cars.is_empty() else _cars[0]


## Modelo por id; null si no existe.
func find(car_id: String) -> CarSpec:
	for spec: CarSpec in _cars:
		if spec.id == car_id:
			return spec
	return null


## Revisa si se puede alquilar car_id con ese dinero, deuda y taxi actual.
func check_rent(car_id: String, current_id: String, money: float, debt: float) -> RentCheck:
	var spec: CarSpec = find(car_id)
	if spec == null:
		return RentCheck.UNKNOWN
	if car_id == current_id:
		return RentCheck.SAME_CAR
	if debt > 0.0:
		return RentCheck.IN_DEBT
	if money < spec.entry_fee:
		return RentCheck.NO_MONEY
	return RentCheck.OK


## Cobra la renta de seconds y la deuda vieja con el dinero que hay; lo que falte queda
## como deuda.
static func charge_rent(
	money: float, debt: float, rent_per_minute: float, seconds: float
) -> RentCharge:
	var owed: float = debt + rent_per_minute * maxf(seconds, 0.0) / SECONDS_PER_MINUTE
	var paid: float = clampf(money, 0.0, owed)
	return RentCharge.new(paid, owed - paid)
