class_name CityShare
extends RefCounted
## Tablero de hegemonía (HU-77): qué parte de la ciudad tiene cada empresa. Cada barrio vale 1 y
## cada negocio shop_weight; la parte de nadie queda libre. Índice 0 = jugador, k + 1 = rival k.
## También el valor de una empresa (HU-79) y la barra de peligro de la ficha (HU-78).


## Parte de la ciudad (0 a 1) de cada empresa. district_owners son los dueños de cada barrio
## (valores de ZoneBoard.Owner); shop_owners, el dueño de cada negocio con dueño (mismos
## valores); shop_total, cuántos negocios tiene la ciudad.
static func shares(
	district_owners: PackedInt32Array,
	shop_owners: PackedInt32Array,
	shop_total: int,
	rival_count: int,
	shop_weight: float
) -> PackedFloat32Array:
	var result: PackedFloat32Array = PackedFloat32Array()
	result.resize(maxi(rival_count, 0) + 1)
	result.fill(0.0)
	var weight: float = maxf(shop_weight, 0.0)
	var total: float = district_owners.size() + maxi(shop_total, 0) * weight
	if total <= 0.0:
		return result
	for owner_value: int in district_owners:
		_add(result, owner_value, 1.0 / total)
	for owner_value: int in shop_owners:
		_add(result, owner_value, weight / total)
	return result


## Empresa rival con la parte más grande (la primera si empatan); -1 si ninguna tiene nada.
static func top_rival(all_shares: PackedFloat32Array) -> int:
	var best: int = -1
	var best_share: float = 0.0
	for index: int in range(1, all_shares.size()):
		if all_shares[index] > best_share:
			best_share = all_shares[index]
			best = index - 1
	return best


## Valor de una empresa: carros, barrios y lo que valen sus negocios.
static func company_value(
	cars: int, districts: int, shop_value: float, per_car: float, per_district: float
) -> float:
	return (
		maxi(cars, 0) * maxf(per_car, 0.0)
		+ maxi(districts, 0) * maxf(per_district, 0.0)
		+ maxf(shop_value, 0.0)
	)


## Llenado de la barra de peligro: días en riesgo sobre los días que faltan para perder.
static func danger(days: int, limit: int) -> float:
	return clampf(float(maxi(days, 0)) / float(maxi(limit, 1)), 0.0, 1.0)


static func _add(result: PackedFloat32Array, owner_value: int, amount: float) -> void:
	var index: int = -1
	if owner_value == ZoneBoard.Owner.PLAYER:
		index = 0
	elif ZoneBoard.rival_of(owner_value) >= 0:
		index = ZoneBoard.rival_of(owner_value) + 1
	if index >= 0 and index < result.size():
		result[index] += amount
