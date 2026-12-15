class_name SaveMigrations
extends RefCounted
## Pasos reales entre versiones del guardado. Cada versión nueva agrega su paso aquí.

## Modelo que reciben las partidas de antes de la agencia de alquiler (v3 -> v4).
const FIRST_RENTAL: String = "compact"
## Vivienda que reciben las partidas de antes de la vivienda (v6 -> v7).
const FIRST_HOME: String = "room"


## Pasos para SaveMigrator: versión de origen -> función que lleva a la siguiente.
static func steps() -> Dictionary:
	return {
		1: v1_to_v2,
		2: v2_to_v3,
		3: v3_to_v4,
		4: v4_to_v5,
		5: v5_to_v6,
		6: v6_to_v7,
		7: v7_to_v8,
		8: v8_to_v9,
		9: v9_to_v10,
		10: v10_to_v11,
		11: v11_to_v12,
		12: v12_to_v13,
		13: v13_to_v14,
		14: v14_to_v15,
		15: v15_to_v16,
		16: v16_to_v17,
		17: v17_to_v18,
		18: v18_to_v19,
	}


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


## Versión 4 (HU-18): el taxi pasa a ser alquilado. Las partidas viejas quedan con el modelo
## más barato de la agencia (FIRST_RENTAL), sin deuda.
static func v3_to_v4(payload: Dictionary) -> Dictionary:
	var result: Dictionary = payload.duplicate(true)
	var car: Dictionary = {}
	var stored: Variant = result.get("car")
	if stored is Dictionary:
		car = stored
	car["model"] = FIRST_RENTAL
	car["owned"] = false
	car["rent_debt"] = 0.0
	result["car"] = car
	return result


## Versión 5 (HU-22): la flotilla pasa a tener varios carros y conductores.
static func v4_to_v5(payload: Dictionary) -> Dictionary:
	var result: Dictionary = payload.duplicate(true)
	var old: Dictionary = {}
	var stored: Variant = result.get("fleet")
	if stored is Dictionary:
		old = stored
	var drivers: Array = []
	if old.get("driver") is Dictionary:
		drivers.append(old["driver"])
	var cars: int = 1 if old.get("second_car", false) == true else 0
	result["fleet"] = {
		"cars": cars, "hired_before": old.get("hired_before", false), "drivers": drivers
	}
	return result


## Versión 6 (HU-20): el taxi guarda sus mejoras; las partidas viejas no tienen ninguna.
static func v5_to_v6(payload: Dictionary) -> Dictionary:
	var result: Dictionary = payload.duplicate(true)
	var stored: Variant = result.get("car")
	if stored is Dictionary:
		var car: Dictionary = stored
		car["upgrades"] = {}
	return result


## Versión 7 (HU-21): vivienda. Las partidas viejas viven alquiladas en el cuarto.
static func v6_to_v7(payload: Dictionary) -> Dictionary:
	var result: Dictionary = payload.duplicate(true)
	result["home"] = {"id": FIRST_HOME, "owned": [], "rent_debt": 0.0, "upgrades": {}}
	return result


## Versión 8 (HU-09): marca del prólogo. Quien ya jugaba no lo ve de golpe al actualizar.
static func v7_to_v8(payload: Dictionary) -> Dictionary:
	var result: Dictionary = payload.duplicate(true)
	result["story"] = {"prologue_seen": true}
	return result


## Versión 9 (HU-23): marcador del día contra el rival, en cero en partidas viejas.
static func v8_to_v9(payload: Dictionary) -> Dictionary:
	var result: Dictionary = payload.duplicate(true)
	result["rival"] = {"elapsed_s": 0.0, "player_trips": 0, "rival_trips": 0}
	return result


## Versión 10 (HU-24): tiempo de juego para la hora y el clima; las partidas viejas empiezan
## el día en cero.
static func v9_to_v10(payload: Dictionary) -> Dictionary:
	var result: Dictionary = payload.duplicate(true)
	result["world"] = {"game_time_s": 0.0}
	return result


## Versión 11 (HU-25): recompensa diaria sin reclamar y sin lingotes.
static func v10_to_v11(payload: Dictionary) -> Dictionary:
	var result: Dictionary = payload.duplicate(true)
	result["rewards"] = {"daily_last_day": -1, "daily_streak": 0, "gold": 0}
	return result


## Versión 12 (HU-26): retos diarios; las partidas viejas los eligen al abrir.
static func v11_to_v12(payload: Dictionary) -> Dictionary:
	var result: Dictionary = payload.duplicate(true)
	var stored: Variant = result.get("rewards")
	if stored is Dictionary:
		var rewards: Dictionary = stored
		rewards["challenges_day"] = -1
		rewards["challenges"] = []
	return result


## Versión 13 (HU-28): pasajeros recurrentes sin viajes todavía.
static func v12_to_v13(payload: Dictionary) -> Dictionary:
	var result: Dictionary = payload.duplicate(true)
	result["passengers"] = {"progress": {}, "trips_since": 0}
	return result


## Versión 14 (HU-29): la historia empieza en el capítulo 1.
static func v13_to_v14(payload: Dictionary) -> Dictionary:
	var result: Dictionary = payload.duplicate(true)
	result["chapters"] = {"chapter": 0, "beat": 0, "trips": 0}
	return result


## Versión 15 (HU-31): la empresa empieza sin mejoras.
static func v14_to_v15(payload: Dictionary) -> Dictionary:
	var result: Dictionary = payload.duplicate(true)
	result["company"] = {"upgrades": {}}
	return result


## Versión 16 (HU-32): sin panadería todavía.
static func v15_to_v16(payload: Dictionary) -> Dictionary:
	var result: Dictionary = payload.duplicate(true)
	result["business"] = {"bakery": 0, "loan_left": 0.0, "pending_s": 0.0}
	return result


## Versión 17 (HU-35): nadie controla barrios todavía.
static func v16_to_v17(payload: Dictionary) -> Dictionary:
	var result: Dictionary = payload.duplicate(true)
	result["zones"] = {"board": {}, "pending_s": 0.0}
	return result


## Versión 18 (HU-37): sin negocios comprados.
static func v17_to_v18(payload: Dictionary) -> Dictionary:
	var result: Dictionary = payload.duplicate(true)
	result["shops"] = {"owned": {}, "pending_s": 0.0}
	return result


## Versión 19 (HU-49): la sede de la empresa empieza como garaje.
static func v18_to_v19(payload: Dictionary) -> Dictionary:
	var result: Dictionary = payload.duplicate(true)
	var company: Dictionary = GameSnapshot.section(result, "company")
	company["hq"] = 0
	result["company"] = company
	return result
