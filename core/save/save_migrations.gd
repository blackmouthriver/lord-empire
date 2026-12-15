class_name SaveMigrations
extends RefCounted
## Pasos reales entre versiones del guardado. Cada versión nueva agrega su paso aquí.


## Pasos para SaveMigrator: versión de origen -> función que lleva a la siguiente.
static func steps() -> Dictionary:
	return {1: v1_to_v2, 2: v2_to_v3}


## Versión 2 (HU-11): agrega la flotilla, vacía en partidas viejas.
static func v1_to_v2(payload: Dictionary) -> Dictionary:
	var result: Dictionary = payload.duplicate(true)
	result["fleet"] = {"second_car": false, "hired_before": false, "driver": null}
	return result


## Versión 3 (HU-07): agrega el desgaste del taxi, nuevo en partidas viejas.
static func v2_to_v3(payload: Dictionary) -> Dictionary:
	var result: Dictionary = payload.duplicate(true)
	result["car"] = {"wear": 0.0, "broken": false}
	return result
