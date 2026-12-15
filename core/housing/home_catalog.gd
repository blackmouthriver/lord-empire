class_name HomeCatalog
extends RefCounted
## Viviendas del barrio y reglas para mudarse, comprar y pagar la renta (HU-21).

## Si se puede mudar a una vivienda: OK, ya vive ahí, falta dinero, hay deuda de renta, no se
## alquila (y no es suya) o no existe.
enum MoveCheck { OK, SAME_HOME, NO_MONEY, IN_DEBT, NOT_FOR_RENT, UNKNOWN }
## Si se puede comprar: OK, ya es suya, no se vende, falta dinero o no existe.
enum BuyCheck { OK, OWNED, NOT_FOR_SALE, NO_MONEY, UNKNOWN }

var _homes: Array[HomeSpec] = []


## Arma el catálogo desde la lista de config, en ese orden; las mal formadas se ignoran.
static func from_list(list: Array) -> HomeCatalog:
	var catalog: HomeCatalog = HomeCatalog.new()
	for item: Variant in list:
		if item is Dictionary:
			var data: Dictionary = item
			var home: HomeSpec = HomeSpec.from_dict(data)
			if home != null:
				catalog._homes.append(home)
	return catalog


## Viviendas en el orden de config (de la más sencilla a la más lujosa).
func homes() -> Array[HomeSpec]:
	return _homes.duplicate()


## La primera vivienda (donde empieza el personaje); null si no hay.
func first() -> HomeSpec:
	return null if _homes.is_empty() else _homes[0]


## Vivienda por id; null si no existe.
func find(home_id: String) -> HomeSpec:
	for home: HomeSpec in _homes:
		if home.id == home_id:
			return home
	return null


## Si se puede mudar a home_id. A una vivienda propia se muda gratis; a una alquilada hay que
## pagar el primer día y no deber renta.
func check_move(
	home_id: String, current_id: String, owned: Array[String], money: float, debt: float
) -> MoveCheck:
	var home: HomeSpec = find(home_id)
	if home == null:
		return MoveCheck.UNKNOWN
	if home_id == current_id:
		return MoveCheck.SAME_HOME
	if owned.has(home_id):
		return MoveCheck.OK
	if not home.is_for_rent():
		return MoveCheck.NOT_FOR_RENT
	if debt > 0.0:
		return MoveCheck.IN_DEBT
	return MoveCheck.OK if money >= home.rent_per_day else MoveCheck.NO_MONEY


## Si se puede comprar home_id con money.
func check_buy(home_id: String, owned: Array[String], money: float) -> BuyCheck:
	var home: HomeSpec = find(home_id)
	if home == null:
		return BuyCheck.UNKNOWN
	if owned.has(home_id):
		return BuyCheck.OWNED
	if not home.is_for_sale():
		return BuyCheck.NOT_FOR_SALE
	return BuyCheck.OK if money >= home.buy_cost else BuyCheck.NO_MONEY


## Cobra seconds de renta de rent_per_day (un día dura day_seconds). Lo que no alcanza queda
## como deuda, que se paga primero.
static func charge_rent(
	money: float, debt: float, rent_per_day: float, day_seconds: float, seconds: float
) -> RentCharge:
	var owed: float = debt
	if day_seconds > 0.0:
		owed += rent_per_day * maxf(seconds, 0.0) / day_seconds
	var paid: float = clampf(money, 0.0, owed)
	return RentCharge.new(paid, owed - paid)


## true si home_id y cada vivienda de owned existen (para revisar un guardado).
func knows_all(home_id: String, owned: Array[String]) -> bool:
	if find(home_id) == null:
		return false
	for owned_id: String in owned:
		if find(owned_id) == null:
			return false
	return true
