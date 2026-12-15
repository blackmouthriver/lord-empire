class_name GameSnapshot
extends RefCounted
## Foto de la partida lista para guardar: pasa del estado del juego a un diccionario y de vuelta.
##
## from_dict() no confía en el archivo: si falta un dato o tiene otro tipo, devuelve null.
## Los límites (dinero creíble, gasolina dentro del tanque...) los revisa SaveSanity.

## Versión actual del formato. Si cambia, se agrega un paso en SaveMigrator.
const VERSION: int = 4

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
var has_second_car: bool = false
var has_hired_before: bool = false
var driver_hired: bool = false
var driver_node: int = 0
## Salario pendiente y segundos sin cobrar del conductor.
var driver_debt: float = 0.0
var driver_unpaid_s: float = 0.0
var driver_warned: bool = false
## Desgaste del taxi (0 a 1) y si está averiado (HU-07).
var wear: float = 0.0
var broken: bool = false
## Modelo del taxi, si es propio y la renta sin pagar (HU-18).
var car_id: String = ""
var car_owned: bool = false
var rent_debt: float = 0.0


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
		"last_free_tow_at": _tow_time_or_null(),
		"trip": _trip_or_null(now),
		"fleet": _fleet_to_dict(),
		"car":
		{
			"model": car_id,
			"owned": car_owned,
			"rent_debt": rent_debt,
			"wear": wear,
			"broken": broken,
		},
	}


## Hora de la grúa gratis, o null si nunca se usó (JSON no guarda infinito).
func _tow_time_or_null() -> Variant:
	if is_inf(last_free_tow_at):
		return null
	return last_free_tow_at


func _trip_or_null(now: float) -> Variant:
	if trip == null:
		return null
	return _trip_to_dict(trip, now)


## Arma la foto desde un diccionario guardado; null si está incompleto o mal formado.
## El viaje en curso sigue con el tiempo que llevaba: el tiempo con el juego cerrado no cuenta.
static func from_dict(data: Dictionary, now: float) -> GameSnapshot:
	var snapshot: GameSnapshot = GameSnapshot.new()
	if not snapshot._read_player(data) or not snapshot._read_trip(data.get("trip"), now):
		return null
	var fleet: Variant = data.get("fleet")
	if not fleet is Dictionary:
		return null
	var fleet_data: Dictionary = fleet
	if not snapshot._read_fleet(fleet_data):
		return null
	var car: Variant = data.get("car")
	if not car is Dictionary:
		return null
	var car_data: Dictionary = car
	if not snapshot._read_car(car_data):
		return null
	return snapshot


## Lee el taxi (modelo, renta y desgaste); false si está mal formado.
func _read_car(car: Dictionary) -> bool:
	var numbers: Dictionary[String, float] = _read_numbers(car, ["wear", "rent_debt"])
	var model: Variant = car.get("model")
	var owned: Variant = car.get("owned")
	var stored_broken: Variant = car.get("broken")
	if numbers.is_empty() or not model is String or not owned is bool:
		return false
	if not stored_broken is bool:
		return false
	wear = numbers["wear"]
	rent_debt = numbers["rent_debt"]
	car_id = model
	car_owned = owned
	broken = stored_broken
	return true


## Lee dinero, nombre, nivel, taxi, reputación y gasolina; false si algo está mal formado.
func _read_player(data: Dictionary) -> bool:
	var numbers: Dictionary[String, float] = _read_numbers(
		data, ["saved_at", "level", "xp", "taxi_node", "reputation", "fuel"]
	)
	var money_data: Variant = data.get("money")
	var stored_name: Variant = data.get("player_name")
	var stored_stranded: Variant = data.get("stranded")
	var tow_at: Variant = data.get("last_free_tow_at")
	if numbers.is_empty() or not money_data is Dictionary or not stored_name is String:
		return false
	if not stored_stranded is bool or not (tow_at == null or _is_number(tow_at)):
		return false
	var money_dict: Dictionary = money_data
	var money_value: BigNumber = _read_money(money_dict)
	if money_value == null:
		return false
	saved_at = numbers["saved_at"]
	money = money_value
	player_name = stored_name
	level = int(numbers["level"])
	xp = numbers["xp"]
	taxi_node = int(numbers["taxi_node"])
	reputation = int(numbers["reputation"])
	fuel = numbers["fuel"]
	stranded = stored_stranded
	last_free_tow_at = -INF
	if tow_at != null:
		var tow_time: float = tow_at
		last_free_tow_at = tow_time
	return true


## Lee el viaje en curso (null = sin viaje); false si está mal formado.
func _read_trip(stored_trip: Variant, now: float) -> bool:
	if stored_trip == null:
		return true
	if not stored_trip is Dictionary:
		return false
	var trip_data: Dictionary = stored_trip
	trip = _trip_from_dict(trip_data, now)
	return trip != null


func _fleet_to_dict() -> Dictionary:
	var driver: Variant = null
	if driver_hired:
		driver = {
			"node": driver_node,
			"debt": driver_debt,
			"unpaid_s": driver_unpaid_s,
			"warned": driver_warned,
		}
	return {"second_car": has_second_car, "hired_before": has_hired_before, "driver": driver}


## Lee la flotilla; false si está mal formada.
func _read_fleet(fleet: Dictionary) -> bool:
	var second_car: Variant = fleet.get("second_car")
	var hired_before: Variant = fleet.get("hired_before")
	if not second_car is bool or not hired_before is bool:
		return false
	has_second_car = second_car
	has_hired_before = hired_before
	var driver: Variant = fleet.get("driver")
	if driver == null:
		return true
	if not driver is Dictionary:
		return false
	var driver_data: Dictionary = driver
	var numbers: Dictionary[String, float] = _read_numbers(
		driver_data, ["node", "debt", "unpaid_s"]
	)
	var warned: Variant = driver_data.get("warned")
	if numbers.is_empty() or not warned is bool:
		return false
	driver_hired = true
	driver_node = int(numbers["node"])
	driver_debt = numbers["debt"]
	driver_unpaid_s = numbers["unpaid_s"]
	driver_warned = warned
	return true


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
	var numbers: Dictionary[String, float] = _read_numbers(
		data,
		["order_id", "origin", "destination", "distance", "time_limit_s", "phase", "elapsed_s"]
	)
	var pay_data: Variant = data.get("pay")
	if numbers.is_empty() or not pay_data is Dictionary:
		return null
	var pay_dict: Dictionary = pay_data
	var pay: BigNumber = _read_money(pay_dict)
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
	var numbers: Dictionary[String, float] = _read_numbers(data, ["m", "e"])
	if numbers.is_empty():
		return null
	return BigNumber.new(numbers["m"], int(numbers["e"]))


## Lee las llaves como números finitos; vacío si alguna falta o no es número.
static func _read_numbers(data: Dictionary, keys: Array[String]) -> Dictionary[String, float]:
	var result: Dictionary[String, float] = {}
	for key: String in keys:
		var raw: Variant = data.get(key)
		if not _is_number(raw):
			return {}
		var number: float = raw
		result[key] = number
	return result


static func _is_number(value: Variant) -> bool:
	if value is int:
		return true
	if value is float:
		var number: float = value
		return is_finite(number)
	return false
