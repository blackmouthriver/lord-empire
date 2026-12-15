class_name ZoneBoard
extends RefCounted
## Dominio por zonas (HU-35): viajes del jugador y del rival en cada barrio durante los últimos
## window_days días de juego, y quién controla cada barrio.
##
## Guarda un casillero por día; al pasar un día se borra el más viejo. Quien tiene más viajes
## en la ventana controla el barrio; con empate se queda el dueño anterior.

enum Owner { NONE, PLAYER, RIVAL }

var district_count: int
var day_s: float
var window_days: int
## Segundos del día de juego actual.
var elapsed_s: float = 0.0
## Casillero del día actual dentro de la ventana.
var slot: int = 0
## [día][barrio] -> viajes.
var _player: Array[PackedInt32Array] = []
var _rival: Array[PackedInt32Array] = []
var _owners: PackedInt32Array = PackedInt32Array()


func _init(p_district_count: int, p_day_s: float, p_window_days: int) -> void:
	district_count = maxi(p_district_count, 0)
	day_s = maxf(p_day_s, 1.0)
	window_days = maxi(p_window_days, 1)
	_reset()


## Suma un viaje del jugador (o sus conductores) en el barrio. Devuelve true si cambió el dueño.
func add_player(district: int) -> bool:
	return _add(_player, district)


## Suma un viaje del rival en el barrio. Devuelve true si cambió el dueño.
func add_rival(district: int) -> bool:
	return _add(_rival, district)


## Avanza seconds de juego; al pasar días borra los viejos. Devuelve los barrios que cambiaron
## de dueño.
func advance(seconds: float) -> Array[int]:
	elapsed_s += maxf(seconds, 0.0)
	var changed: Array[int] = []
	while elapsed_s >= day_s:
		elapsed_s -= day_s
		slot = (slot + 1) % window_days
		_player[slot].fill(0)
		_rival[slot].fill(0)
		for district: int in district_count:
			if _update_owner(district) and not changed.has(district):
				changed.append(district)
	return changed


## Viajes del jugador en la ventana para ese barrio.
func player_trips(district: int) -> int:
	return _total(_player, district)


## Viajes del rival en la ventana para ese barrio.
func rival_trips(district: int) -> int:
	return _total(_rival, district)


## Dueño del barrio.
func owner(district: int) -> Owner:
	if district < 0 or district >= district_count:
		return Owner.NONE
	return _owners[district] as Owner


## Viajes que le faltan al jugador para ganar el barrio; 0 si ya es suyo.
func trips_to_win(district: int) -> int:
	if owner(district) == Owner.PLAYER:
		return 0
	return maxi(rival_trips(district) - player_trips(district) + 1, 1)


## Cantidad de barrios del jugador.
func player_count() -> int:
	var count: int = 0
	for district: int in district_count:
		if owner(district) == Owner.PLAYER:
			count += 1
	return count


## Ingreso pasivo de owned barrios durante seconds de juego, a per_minute cada uno.
static func income(owned: int, per_minute: float, seconds: float) -> float:
	return maxi(owned, 0) * maxf(per_minute, 0.0) * maxf(seconds, 0.0) / 60.0


## Datos para el guardado.
func to_dict() -> Dictionary:
	var player: Array = []
	var rival: Array = []
	for day: int in window_days:
		player.append(Array(_player[day]))
		rival.append(Array(_rival[day]))
	return {
		"elapsed_s": elapsed_s,
		"slot": slot,
		"player": player,
		"rival": rival,
		"owners": Array(_owners),
	}


## Carga datos guardados; false (y queda en cero) si no calzan con los barrios y la ventana.
func restore(data: Dictionary) -> bool:
	_reset()
	var ok: bool = (
		_read_days(data.get("player"), _player)
		and _read_days(data.get("rival"), _rival)
		and _read_owners(data.get("owners"))
		and _read_clock(data.get("elapsed_s"), data.get("slot"))
	)
	if not ok:
		_reset()
	return ok


func _add(counts: Array[PackedInt32Array], district: int) -> bool:
	if district < 0 or district >= district_count:
		return false
	counts[slot][district] += 1
	return _update_owner(district)


func _update_owner(district: int) -> bool:
	var mine: int = player_trips(district)
	var theirs: int = rival_trips(district)
	var next: int = _owners[district]
	if mine > theirs:
		next = Owner.PLAYER
	elif theirs > mine:
		next = Owner.RIVAL
	elif mine == 0:
		next = Owner.NONE
	var changed: bool = next != _owners[district]
	_owners[district] = next
	return changed


func _total(counts: Array[PackedInt32Array], district: int) -> int:
	if district < 0 or district >= district_count:
		return 0
	var total: int = 0
	for day: PackedInt32Array in counts:
		total += day[district]
	return total


func _reset() -> void:
	elapsed_s = 0.0
	slot = 0
	_player = _empty_days()
	_rival = _empty_days()
	_owners = PackedInt32Array()
	_owners.resize(district_count)
	_owners.fill(Owner.NONE)


func _empty_days() -> Array[PackedInt32Array]:
	var days: Array[PackedInt32Array] = []
	for day: int in window_days:
		var counts: PackedInt32Array = PackedInt32Array()
		counts.resize(district_count)
		counts.fill(0)
		days.append(counts)
	return days


func _read_days(raw: Variant, into: Array[PackedInt32Array]) -> bool:
	if not raw is Array or (raw as Array).size() != window_days:
		return false
	var days: Array = raw
	for day: int in window_days:
		var counts: PackedInt32Array = _read_counts(days[day], 0)
		if counts.is_empty() and district_count > 0:
			return false
		into[day] = counts
	return true


func _read_owners(raw: Variant) -> bool:
	var owners: PackedInt32Array = _read_counts(raw, Owner.RIVAL)
	if owners.is_empty() and district_count > 0:
		return false
	_owners = owners
	return true


## Lista de district_count enteros entre 0 y max_value (sin tope si es 0); vacía si no calza.
func _read_counts(raw: Variant, max_value: int) -> PackedInt32Array:
	var result: PackedInt32Array = PackedInt32Array()
	if not raw is Array or (raw as Array).size() != district_count:
		return result
	for value: Variant in raw:
		var ok: bool = (value is int or value is float) and float(value) >= 0.0
		if not ok or (max_value > 0 and float(value) > max_value):
			return PackedInt32Array()
		result.append(int(value))
	return result


func _read_clock(raw_elapsed: Variant, raw_slot: Variant) -> bool:
	var numbers: bool = (
		(raw_elapsed is float or raw_elapsed is int) and (raw_slot is float or raw_slot is int)
	)
	if not numbers:
		return false
	elapsed_s = clampf(float(raw_elapsed), 0.0, day_s)
	slot = int(raw_slot)
	return slot >= 0 and slot < window_days
