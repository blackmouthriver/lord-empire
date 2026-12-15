class_name SaveSanity
extends RefCounted
## Revisa que un guardado sea creíble antes de usarlo: valores dentro de sus rangos, lugares
## que existen en el mapa y un dinero que no saltó de golpe frente al guardado anterior.


## true si snapshot es creíble. previous es el guardado anterior (respaldo) o null.
static func is_plausible(
	snapshot: GameSnapshot, limits: SaveLimits, previous: GameSnapshot = null
) -> bool:
	if not _are_values_in_range(snapshot, limits):
		return false
	if not limits.graph.has_node(snapshot.taxi_node):
		return false
	if not _is_name_ok(snapshot.player_name, limits):
		return false
	if snapshot.trip != null and not _is_trip_ok(snapshot.trip, limits):
		return false
	if not _are_owned_things_ok(snapshot, limits):
		return false
	return previous == null or is_money_growth_ok(previous.money, snapshot.money, limits)


## true si el dinero pasó de before a after sin crecer más de lo creíble.
static func is_money_growth_ok(before: BigNumber, after: BigNumber, limits: SaveLimits) -> bool:
	var allowed: BigNumber = before.multiply_float(limits.max_money_growth)
	var floor_value: BigNumber = BigNumber.from_float(limits.money_growth_floor)
	if floor_value.compare(allowed) > 0:
		allowed = floor_value
	return allowed.is_greater_or_equal(after)


static func _are_values_in_range(snapshot: GameSnapshot, limits: SaveLimits) -> bool:
	if snapshot.money.is_negative() or snapshot.level < 1 or snapshot.xp < 0.0:
		return false
	if snapshot.fuel < 0.0 or snapshot.fuel > limits.tank_liters:
		return false
	if snapshot.wear < 0.0 or snapshot.wear > WearRules.MAX_WEAR:
		return false
	return (
		snapshot.reputation >= limits.reputation_min
		and snapshot.reputation <= limits.reputation_max
	)


## El nombre puede estar vacío (aún no lo eligió) o cumplir las reglas de NameRules.
static func _is_name_ok(player_name: String, limits: SaveLimits) -> bool:
	if player_name.is_empty():
		return true
	var check: NameRules.NameCheck = NameRules.check(
		player_name, limits.name_min_length, limits.name_max_length
	)
	return check == NameRules.NameCheck.OK


static func _is_trip_ok(trip: Trip, limits: SaveLimits) -> bool:
	var order: Order = trip.order
	if not limits.graph.has_node(order.origin) or not limits.graph.has_node(order.destination):
		return false
	return order.distance >= 0 and order.time_limit_s > 0.0 and not order.pay.is_negative()


## La flotilla: no más carros que el tope, no más conductores que carros, y cada conductor en
## una esquina que existe y sin deudas negativas.
static func _is_fleet_ok(snapshot: GameSnapshot, limits: SaveLimits) -> bool:
	if snapshot.fleet_cars < 0 or snapshot.fleet_cars > limits.max_cars:
		return false
	if snapshot.drivers.size() > snapshot.fleet_cars:
		return false
	for record: DriverRecord in snapshot.drivers:
		if not limits.graph.has_node(record.node):
			return false
		if record.debt < 0.0 or record.unpaid_s < 0.0:
			return false
	return true


## Flotilla, mejoras y vivienda.
static func _are_owned_things_ok(snapshot: GameSnapshot, limits: SaveLimits) -> bool:
	return (
		_is_fleet_ok(snapshot, limits)
		and _are_upgrades_ok(snapshot, limits)
		and _is_home_ok(snapshot, limits)
	)


## Las mejoras del taxi y de la vivienda: ramas conocidas y niveles dentro de su máximo.
static func _are_upgrades_ok(snapshot: GameSnapshot, limits: SaveLimits) -> bool:
	if limits.upgrades != null and not limits.upgrades.is_valid_levels(snapshot.taxi_upgrades):
		return false
	var home_tree: UpgradeTree = limits.home_upgrades
	return home_tree == null or home_tree.is_valid_levels(snapshot.home_upgrades)


## La vivienda: existe, las propias existen y la deuda no es negativa.
static func _is_home_ok(snapshot: GameSnapshot, limits: SaveLimits) -> bool:
	if snapshot.home_rent_debt < 0.0:
		return false
	return limits.homes == null or limits.homes.knows_all(snapshot.home_id, snapshot.owned_homes)
