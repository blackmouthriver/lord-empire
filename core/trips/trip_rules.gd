class_name TripRules
extends RefCounted
## Reglas para aceptar un pedido y para avisar si la gasolina no alcanza.

## Resultado de revisar si se puede aceptar un pedido.
enum AcceptCheck { OK, BUSY, NO_ROUTE, BROKEN, CHAUFFEUR }


## Revisa si se puede aceptar: el taxi debe estar libre, sin avería y con ruta al origen, y el
## jugador debe ir al volante (HU-54: chauffeur es true si su taxi lo maneja un conductor).
static func check_accept(
	has_active_trip: bool,
	route_to_origin_found: bool,
	broken: bool = false,
	chauffeur: bool = false
) -> AcceptCheck:
	if chauffeur:
		return AcceptCheck.CHAUFFEUR
	if broken:
		return AcceptCheck.BROKEN
	if has_active_trip:
		return AcceptCheck.BUSY
	if not route_to_origin_found:
		return AcceptCheck.NO_ROUTE
	return AcceptCheck.OK


## Litros para ir al origen y luego al destino.
static func fuel_needed(pickup_distance: int, trip_distance: int, fuel_per_unit: float) -> float:
	return (pickup_distance + trip_distance) * fuel_per_unit


## true si la gasolina alcanza para recoger y llevar al pasajero.
static func is_fuel_enough(
	fuel: float, pickup_distance: int, trip_distance: int, fuel_per_unit: float
) -> bool:
	return fuel >= fuel_needed(pickup_distance, trip_distance, fuel_per_unit) - 0.000001
