class_name WearRules
extends RefCounted
## Reglas del desgaste del taxi (HU-07): sube con cada viaje, pasado un umbral el taxi puede
## fallar a mitad de carrera y repararlo cuesta según cuánto desgaste tiene.
##
## El desgaste es una fracción: 0 (nuevo) a MAX_WEAR (1, todo gastado).

const MAX_WEAR: float = 1.0


## Desgaste después de sumar amount, dentro de 0..MAX_WEAR.
static func add(wear: float, amount: float) -> float:
	return clampf(wear + amount, 0.0, MAX_WEAR)


## true si el desgaste pasó el umbral de riesgo.
static func is_risky(wear: float, threshold: float) -> bool:
	return wear > threshold


## Tira el dado al empezar un viaje: true si el taxi fallará a mitad de carrera.
## Solo puede fallar si el desgaste pasó el umbral.
static func rolls_breakdown(
	wear: float, threshold: float, chance: float, rng: RandomNumberGenerator
) -> bool:
	if not is_risky(wear, threshold):
		return false
	return rng.randf_range(0.0, 1.0) < chance


## Lo que cuesta dejar el desgaste en 0. full_cost es el precio con el desgaste al máximo.
static func repair_cost(wear: float, full_cost: float) -> BigNumber:
	return BigNumber.from_float(ceilf(clampf(wear, 0.0, MAX_WEAR) * full_cost))


## Desgaste que deja la reparación de emergencia (gratis, solo con el taxi averiado y sin
## dinero): lo deja justo en el umbral, sin riesgo pero sin margen.
static func emergency_wear(wear: float, threshold: float) -> float:
	return minf(wear, threshold)
