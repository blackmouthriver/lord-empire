class_name FleetRules
extends RefCounted
## Reglas de la flotilla (HU-22): cuánto cuesta el siguiente carro para conductores y cuántos
## se pueden tener.


## Precio del siguiente carro cuando ya se tienen owned_cars: el primero cuesta base_cost y cada
## uno sube growth veces.
static func next_car_cost(owned_cars: int, base_cost: float, growth: float) -> BigNumber:
	return BigNumber.from_float(roundf(base_cost * pow(growth, maxi(owned_cars, 0))))


## true si todavía se puede comprar otro carro.
static func can_add_car(owned_cars: int, max_cars: int) -> bool:
	return owned_cars < max_cars


## true si hay un carro sin conductor.
static func has_free_car(owned_cars: int, drivers: int) -> bool:
	return drivers < owned_cars
