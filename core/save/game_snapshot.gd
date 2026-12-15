class_name GameSnapshot
extends RefCounted
## Foto de la partida lista para guardar: pasa del estado del juego a un diccionario y de vuelta.
##
## from_dict() no confía en el archivo: si falta un dato o tiene otro tipo, devuelve null.
## Los límites (dinero creíble, gasolina dentro del tanque...) los revisa SaveSanity.

## Versión actual del formato. Si cambia, se agrega un paso en SaveMigrator.
const VERSION: int = 12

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
## Carros para conductores (HU-22) y si alguna vez se contrató.
var fleet_cars: int = 0
var has_hired_before: bool = false
## Conductores contratados.
var drivers: Array[DriverRecord] = []
## Desgaste del taxi (0 a 1) y si está averiado (HU-07).
var wear: float = 0.0
var broken: bool = false
## Modelo del taxi, si es propio y la renta sin pagar (HU-18).
var car_id: String = ""
var car_owned: bool = false
var rent_debt: float = 0.0
## Mejoras del taxi propio (HU-20): id de rama -> nivel.
var taxi_upgrades: Dictionary = {}
## Vivienda (HU-21).
var home_id: String = ""
var owned_homes: Array[String] = []
var home_rent_debt: float = 0.0
var home_upgrades: Dictionary = {}
## Historia (HU-09).
var prologue_seen: bool = false
## Marcador del día contra el rival (HU-23): segundos del día y viajes de cada empresa.
var rival_elapsed_s: float = 0.0
var rival_player_trips: int = 0
var rival_trips: int = 0
## Segundos de juego activo (HU-24): de aquí salen la hora y el clima.
var game_time_s: float = 0.0
## Recompensa diaria y lingotes (HU-25).
var daily_last_day: int = -1
var daily_streak: int = 0
var gold_bars: int = 0
## Retos diarios (HU-26): día y retos como diccionarios ({id, target, progress, claimed}).
var challenges_day: int = -1
var challenges: Array[Dictionary] = []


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
		"story": {"prologue_seen": prologue_seen},
		"rival":
		{
			"elapsed_s": rival_elapsed_s,
			"player_trips": rival_player_trips,
			"rival_trips": rival_trips,
		},
		"world": {"game_time_s": game_time_s},
		"rewards":
		{
			"daily_last_day": daily_last_day,
			"daily_streak": daily_streak,
			"gold": gold_bars,
			"challenges_day": challenges_day,
			"challenges": challenges.duplicate(true),
		},
		"home":
		{
			"id": home_id,
			"owned": owned_homes.duplicate(),
			"rent_debt": home_rent_debt,
			"upgrades": home_upgrades.duplicate(),
		},
		"car":
		{
			"model": car_id,
			"owned": car_owned,
			"rent_debt": rent_debt,
			"wear": wear,
			"broken": broken,
			"upgrades": taxi_upgrades.duplicate(),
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
	var fleet: Dictionary = _section(data, "fleet")
	var car: Dictionary = _section(data, "car")
	var home: Dictionary = _section(data, "home")
	var seen: Variant = _section(data, "story").get("prologue_seen")
	if not snapshot._read_fleet(fleet) or not snapshot._read_car(car):
		return null
	if not snapshot._read_home(home) or not seen is bool:
		return null
	if not snapshot._read_rival(_section(data, "rival"), _section(data, "world")):
		return null
	if not snapshot._read_rewards(_section(data, "rewards")):
		return null
	snapshot.prologue_seen = seen
	return snapshot


## Lee la racha diaria, los lingotes (HU-25) y los retos (HU-26); false si están mal formados.
## Cada reto lo revisa después ChallengeCatalog.restore.
func _read_rewards(rewards: Dictionary) -> bool:
	var numbers: Dictionary[String, float] = _read_numbers(
		rewards, ["daily_last_day", "daily_streak", "gold", "challenges_day"]
	)
	var list: Variant = rewards.get("challenges")
	if numbers.is_empty() or not list is Array:
		return false
	daily_last_day = int(numbers["daily_last_day"])
	daily_streak = int(numbers["daily_streak"])
	gold_bars = int(numbers["gold"])
	challenges_day = int(numbers["challenges_day"])
	var stored: Array = list
	for item: Variant in stored:
		if not item is Dictionary:
			return false
		challenges.append(item)
	return true


## Lee el marcador del rival (HU-23) y el tiempo de juego (HU-24); false si están mal formados.
func _read_rival(rival: Dictionary, world: Dictionary) -> bool:
	var numbers: Dictionary[String, float] = _read_numbers(
		rival, ["elapsed_s", "player_trips", "rival_trips"]
	)
	if numbers.is_empty():
		return false
	var time: Dictionary[String, float] = _read_numbers(world, ["game_time_s"])
	if time.is_empty():
		return false
	game_time_s = time["game_time_s"]
	rival_elapsed_s = numbers["elapsed_s"]
	rival_player_trips = int(numbers["player_trips"])
	rival_trips = int(numbers["rival_trips"])
	return true


## Sección data[key] como diccionario; vacío si falta o no es un diccionario.
static func _section(data: Dictionary, key: String) -> Dictionary:
	var stored: Variant = data.get(key)
	return stored if stored is Dictionary else {}


## Lee la vivienda (HU-21); false si está mal formada.
func _read_home(home: Dictionary) -> bool:
	var stored_id: Variant = home.get("id")
	var stored_owned: Variant = home.get("owned")
	var stored_debt: Variant = home.get("rent_debt")
	var stored_upgrades: Variant = home.get("upgrades")
	if not stored_id is String or not stored_owned is Array or not _is_number(stored_debt):
		return false
	if not stored_upgrades is Dictionary:
		return false
	var owned_list: Array = stored_owned
	for item: Variant in owned_list:
		if not item is String:
			return false
		owned_homes.append(item)
	home_id = stored_id
	home_rent_debt = stored_debt
	var upgrades: Dictionary = stored_upgrades
	home_upgrades = upgrades.duplicate()
	return true


## Lee el taxi (modelo, renta y desgaste); false si está mal formado.
func _read_car(car: Dictionary) -> bool:
	var numbers: Dictionary[String, float] = _read_numbers(car, ["wear", "rent_debt"])
	var model: Variant = car.get("model")
	var owned: Variant = car.get("owned")
	var stored_broken: Variant = car.get("broken")
	if numbers.is_empty() or not model is String or not owned is bool:
		return false
	var stored_upgrades: Variant = car.get("upgrades")
	if not stored_broken is bool or not stored_upgrades is Dictionary:
		return false
	var upgrades: Dictionary = stored_upgrades
	taxi_upgrades = upgrades.duplicate()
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
	var list: Array[Dictionary] = []
	for record: DriverRecord in drivers:
		list.append(record.to_dict())
	return {"cars": fleet_cars, "hired_before": has_hired_before, "drivers": list}


## Lee la flotilla; false si está mal formada.
func _read_fleet(fleet: Dictionary) -> bool:
	var cars: Variant = fleet.get("cars")
	var hired_before: Variant = fleet.get("hired_before")
	var list: Variant = fleet.get("drivers")
	if not _is_number(cars) or not hired_before is bool or not list is Array:
		return false
	var cars_value: float = cars
	fleet_cars = int(cars_value)
	has_hired_before = hired_before
	var stored: Array = list
	for item: Variant in stored:
		if not item is Dictionary:
			return false
		var item_data: Dictionary = item
		var record: DriverRecord = DriverRecord.from_dict(item_data)
		if record == null:
			return false
		drivers.append(record)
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
