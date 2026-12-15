class_name FuelRules
extends RefCounted
## Reglas de la gasolina: consumo por cuadra, costo de llenar el tanque y la grúa.

## Cómo se puede pedir la grúa.
enum TowOption { PAID, FREE, UNAVAILABLE }


## Litros que se gastan al recorrer distance cuadras.
static func consumption(distance: float, per_unit: float) -> float:
	return distance * per_unit


## Gasolina que queda después de gastar liters; nunca menos de 0.
static func burn(fuel: float, liters: float) -> float:
	return maxf(fuel - liters, 0.0)


## Costo de llenar el tanque: litros que faltan por el precio del litro.
static func refill_cost(fuel: float, capacity: float, price_per_liter: float) -> BigNumber:
	return BigNumber.from_float(maxf(capacity - fuel, 0.0) * price_per_liter)


## Grúa pagada si alcanza el dinero; si no, gratis una vez cada cooldown_s; si no, no hay.
static func tow_option(
	money: BigNumber, tow_cost: float, last_free_tow_at: float, now: float, cooldown_s: float
) -> TowOption:
	if money.is_greater_or_equal(BigNumber.from_float(tow_cost)):
		return TowOption.PAID
	if seconds_until_free_tow(last_free_tow_at, now, cooldown_s) <= 0.0:
		return TowOption.FREE
	return TowOption.UNAVAILABLE


## Segundos que faltan para volver a tener grúa gratis (0 si ya está disponible).
static func seconds_until_free_tow(last_free_tow_at: float, now: float, cooldown_s: float) -> float:
	if is_inf(last_free_tow_at):
		return 0.0
	return maxf(last_free_tow_at + cooldown_s - now, 0.0)
