class_name GameSnapshot
extends RefCounted
## Foto de la partida lista para guardar: pasa del estado del juego a un diccionario y de vuelta.
##
## from_dict() no confía en el archivo: si falta un dato o tiene otro tipo, devuelve null.
## Los límites (dinero creíble, gasolina dentro del tanque...) los revisa SaveSanity.

## Versión actual del formato. Si cambia, se agrega un paso en SaveMigrator.
const VERSION: int = 1

var saved_at: float = 0.0
var money: BigNumber = BigNumber.zero()
var player_name: String = ""
var level: int = 1
var xp: float = 0.0
var taxi_node: int = 0
var reputation: int = 0
var fuel: float = 0.0
var stranded: bool = false
## Hora de la última grúa gratis; -INF si nunca se usó.
var last_free_tow_at: float = -INF
## Viaje en curso; null si no hay.
var trip: Trip = null


## Diccionario para guardar. now sirve para guardar cuánto lleva el viaje en curso.
func to_dict(now: float) -> Dictionary:
	return {
		SaveMigrator.VERSION_KEY: VERSION,
		"saved_at": now,
		"money": money.to_dict(),
		"player_name": player_name,
		"level": level,
		"xp": xp,
		"taxi_node": taxi_node,
		"reputation": reputation,
		"fuel": fuel,
		"stranded": stranded,
		"last_free_tow_at": null if is_inf(last_free_tow_at) else last_free_tow_at,
		"trip": null if trip == null else _trip_to_dict(trip, now),
	}


## Arma la foto desde un diccionario guardado; null si está incompleto o mal formado.
## El viaje en curso sigue con el tiempo que llevaba: el tiempo con el juego cerrado no cuenta.
static func from_dict(data: Dictionary, now: float) -> GameSnapshot:
	var numbers: Dictionary = _read_numbers(
		data, ["saved_at", "level", "xp", "taxi_node", "reputation", "fuel"]
	)
	var money_data: Variant = data.get("money")
	var stored_name: Variant = data.get("player_name")
	var stored_stranded: Variant = data.get("stranded")
	var tow_at: Variant = data.get("last_free_tow_at")
	if numbers.is_empty() or not money_data is Dictionary or not stored_name is String:
		return null
	if not stored_stranded is bool or not (tow_at == null or _is_number(tow_at)):
		return null
	var money_value: BigNumber = _read_money(money_data)
	if money_value == null:
		return null
	var snapshot: GameSnapshot = GameSnapshot.new()
	snapshot.saved_at = numbers["saved_at"]
	snapshot.money = money_value
	snapshot.player_name = stored_name
	snapshot.level = int(numbers["level"])
	snapshot.xp = numbers["xp"]
	snapshot.taxi_node = int(numbers["taxi_node"])
	snapshot.reputation = int(numbers["reputation"])
	snapshot.fuel = numbers["fuel"]
	snapshot.stranded = stored_stranded
	snapshot.last_free_tow_at = -INF if tow_at == null else float(tow_at)
	var stored_trip: Variant = data.get("trip")
	if stored_trip != null:
		if not stored_trip is Dictionary:
			return null
		snapshot.trip = _trip_from_dict(stored_trip, now)
		if snapshot.trip == null:
			return null
	return snapshot


static func _trip_to_dict(active: Trip, now: float) -> Dictionary:
	return {
		"order_id": active.order.id,
		"origin": active.order.origin,
		"destination": active.order.destination,
		"distance": active.order.distance,
		"pay": active.order.pay.to_dict(),
		"time_limit_s": active.order.time_limit_s,
		"phase": active.phase,
		"elapsed_s": maxf(now - active.accepted_at, 0.0),
	}


static func _trip_from_dict(data: Dictionary, now: float) -> Trip:
	var numbers: Dictionary = _read_numbers(
		data,
		["order_id", "origin", "destination", "distance", "time_limit_s", "phase", "elapsed_s"]
	)
	var pay_data: Variant = data.get("pay")
	if numbers.is_empty() or not pay_data is Dictionary:
		return null
	var pay: BigNumber = _read_money(pay_data)
	var phase: int = int(numbers["phase"])
	if pay == null or not phase in Trip.Phase.values():
		return null
	var order: Order = Order.new(
		int(numbers["order_id"]),
		int(numbers["origin"]),
		int(numbers["destination"]),
		int(numbers["distance"])
	)
	order.pay = pay
	order.time_limit_s = numbers["time_limit_s"]
	var elapsed: float = maxf(numbers["elapsed_s"], 0.0)
	var restored: Trip = Trip.new(order, now - elapsed)
	restored.phase = phase as Trip.Phase
	return restored


static func _read_money(data: Dictionary) -> BigNumber:
	var numbers: Dictionary = _read_numbers(data, ["m", "e"])
	if numbers.is_empty():
		return null
	return BigNumber.new(numbers["m"], int(numbers["e"]))


## Lee las llaves como números finitos; vacío si alguna falta o no es número.
static func _read_numbers(data: Dictionary, keys: Array[String]) -> Dictionary:
	var result: Dictionary = {}
	for key: String in keys:
		var raw: Variant = data.get(key)
		if not _is_number(raw):
			return {}
		result[key] = float(raw)
	return result


static func _is_number(value: Variant) -> bool:
	if value is int:
		return true
	if value is float:
		var number: float = value
		return is_finite(number)
	return false
