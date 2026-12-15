class_name Reputation
extends RefCounted
## Reglas de la reputación del taxista: sube con buenos viajes y baja con rechazos o tardanzas.


## Aplica un cambio a la reputación sin salir de [minimum, maximum].
static func apply(current: int, delta: int, minimum: int, maximum: int) -> int:
	return clampi(current + delta, minimum, maximum)
