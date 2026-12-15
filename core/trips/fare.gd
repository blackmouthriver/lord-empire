class_name Fare
extends RefCounted
## Cobro al dejar al pasajero: pago completo a tiempo o una parte si se llegó tarde.


## Dinero que se cobra. late_ratio es la fracción del pago que se recibe al llegar tarde.
static func payout(pay: BigNumber, on_time: bool, late_ratio: float) -> BigNumber:
	return pay if on_time else pay.multiply_float(late_ratio)


## Cambio de reputación: +bonus a tiempo, -penalty tarde.
static func reputation_delta(on_time: bool, bonus: int, penalty: int) -> int:
	return bonus if on_time else -penalty
