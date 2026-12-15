class_name ZoneBoard
extends RefCounted
## Dominio por zonas (HU-35, HU-55): viajes del jugador y de cada empresa rival en cada barrio
## durante los últimos window_days días de juego, y quién controla cada barrio.
##
## Guarda un casillero por día; al pasar un día se borra el más viejo. Quien tiene más viajes
## en la ventana controla el barrio; con empate se queda el dueño anterior. El dueño es un
## entero: Owner.NONE, Owner.PLAYER o Owner.RIVAL + k para la empresa rival k.

enum Owner { NONE, PLAYER, RIVAL }

var district_count: int
var day_s: float
var window_days: int
var rival_count: int
## Segundos del día de juego actual.
var elapsed_s: float = 0.0
## Casillero del día actual dentro de la ventana.
var slot: int = 0
## [empresa * window_days + día][barrio] -> viajes. Empresa 0 = jugador, k + 1 = rival k.
var _counts: Array[PackedInt32Array] = []
var _owners: PackedInt32Array = PackedInt32Array()


func _init(
	p_district_count: int, p_day_s: float, p_window_days: int, p_rival_count: int = 1
) -> void:
	district_count = maxi(p_district_count, 0)
	day_s = maxf(p_day_s, 1.0)
	window_days = maxi(p_window_days, 1)
	rival_count = maxi(p_rival_count, 1)
	_reset()


## Dueño que representa a la empresa rival k.
static func rival_owner(rival: int) -> int:
	return Owner.RIVAL + maxi(rival, 0)


## Empresa rival que representa owner; -1 si es el jugador o nadie.
static func rival_of(owner_value: int) -> int:
	return owner_value - Owner.RIVAL if owner_value >= Owner.RIVAL else -1


## Suma un viaje del jugador (o sus conductores) en el barrio. Devuelve true si cambió el dueño.
func add_player(district: int) -> bool:
	return _add(0, district)


## Suma un viaje de la empresa rival k en el barrio. Devuelve true si cambió el dueño.
func add_rival(district: int, rival: int = 0) -> bool:
	if rival < 0 or rival >= rival_count:
		return false
	return _add(rival + 1, district)


## Avanza seconds de juego; al pasar días borra los viejos. Devuelve los barrios que cambiaron
## de dueño.
func advance(seconds: float) -> Array[int]:
	elapsed_s += maxf(seconds, 0.0)
	var changed: Array[int] = []
	while elapsed_s >= day_s:
		elapsed_s -= day_s
		slot = (slot + 1) % window_days
		for company: int in rival_count + 1:
			_counts[company * window_days + slot].fill(0)
		for district: int in district_count:
			if _update_owner(district) and not changed.has(district):
				changed.append(district)
	return changed


## Viajes del jugador en la ventana para ese barrio.
func player_trips(district: int) -> int:
	return _total(0, district)


## Viajes de la empresa rival k en la ventana para ese barrio; con k = -1, los del rival que
## más tiene ahí.
func rival_trips(district: int, rival: int = -1) -> int:
	if rival >= 0:
		return _total(rival + 1, district) if rival < rival_count else 0
	var best: int = 0
	for company: int in rival_count:
		best = maxi(best, _total(company + 1, district))
	return best


## Dueño del barrio (Owner.NONE, Owner.PLAYER o rival_owner(k)).
func owner(district: int) -> int:
	if district < 0 or district >= district_count:
		return Owner.NONE
	return _owners[district]


## Viajes que le faltan al jugador para ganar el barrio; 0 si ya es suyo.
func trips_to_win(district: int) -> int:
	if owner(district) == Owner.PLAYER:
		return 0
	return maxi(rival_trips(district) - player_trips(district) + 1, 1)


## Cantidad de barrios del jugador.
func player_count() -> int:
	return count_of(Owner.PLAYER)


## Cantidad de barrios de owner_value.
func count_of(owner_value: int) -> int:
	var count: int = 0
	for district: int in district_count:
		if owner(district) == owner_value:
			count += 1
	return count


## Pasa todo lo de la empresa rival k (viajes y barrios) al jugador (HU-56: compra).
func transfer_rival(rival: int) -> void:
	if rival < 0 or rival >= rival_count:
		return
	for day: int in window_days:
		var from: PackedInt32Array = _counts[(rival + 1) * window_days + day]
		var into: PackedInt32Array = _counts[day]
		for district: int in district_count:
			into[district] += from[district]
		_counts[day] = into
		from.fill(0)
		_counts[(rival + 1) * window_days + day] = from
	for district: int in district_count:
		if _owners[district] == rival_owner(rival):
			_owners[district] = Owner.PLAYER


## Ingreso pasivo de owned barrios durante seconds de juego, a per_minute cada uno.
static func income(owned: int, per_minute: float, seconds: float) -> float:
	return maxi(owned, 0) * maxf(per_minute, 0.0) * maxf(seconds, 0.0) / 60.0


## Datos para el guardado. "rival" es la primera empresa rival (como antes de HU-55) y
## "more_rivals" las demás.
func to_dict() -> Dictionary:
	var more: Array = []
	for rival: int in range(1, rival_count):
		more.append(_days_to_array(rival + 1))
	return {
		"elapsed_s": elapsed_s,
		"slot": slot,
		"player": _days_to_array(0),
		"rival": _days_to_array(1),
		"more_rivals": more,
		"owners": Array(_owners),
	}


## Carga datos guardados; false (y queda en cero) si no calzan con los barrios y la ventana.
## Los guardados de antes de HU-55 no traen "more_rivals": esas empresas empiezan en cero.
func restore(data: Dictionary) -> bool:
	_reset()
	var ok: bool = (
		_read_days(data.get("player"), 0)
		and _read_days(data.get("rival"), 1)
		and _read_more_rivals(data.get("more_rivals"))
		and _read_owners(data.get("owners"))
		and _read_clock(data.get("elapsed_s"), data.get("slot"))
	)
	if not ok:
		_reset()
	return ok


func _add(company: int, district: int) -> bool:
	if district < 0 or district >= district_count:
		return false
	_counts[company * window_days + slot][district] += 1
	return _update_owner(district)


func _update_owner(district: int) -> bool:
	var best: int = 0
	var leaders: Array[int] = []
	for company: int in rival_count + 1:
		var trips: int = _total(company, district)
		if trips > best:
			best = trips
			leaders = [company]
		elif trips == best and trips > 0:
			leaders.append(company)
	var next: int = _owners[district]
	if best == 0:
		next = Owner.NONE
	elif leaders.size() == 1:
		next = Owner.PLAYER if leaders[0] == 0 else rival_owner(leaders[0] - 1)
	var changed: bool = next != _owners[district]
	_owners[district] = next
	return changed


func _total(company: int, district: int) -> int:
	if district < 0 or district >= district_count:
		return 0
	var total: int = 0
	for day: int in window_days:
		total += _counts[company * window_days + day][district]
	return total


func _reset() -> void:
	elapsed_s = 0.0
	slot = 0
	_counts.clear()
	for index: int in (rival_count + 1) * window_days:
		var counts: PackedInt32Array = PackedInt32Array()
		counts.resize(district_count)
		counts.fill(0)
		_counts.append(counts)
	_owners = PackedInt32Array()
	_owners.resize(district_count)
	_owners.fill(Owner.NONE)


func _days_to_array(company: int) -> Array:
	var days: Array = []
	for day: int in window_days:
		days.append(Array(_counts[company * window_days + day]))
	return days


func _read_days(raw: Variant, company: int) -> bool:
	if not raw is Array or (raw as Array).size() != window_days:
		return false
	var days: Array = raw
	for day: int in window_days:
		var counts: PackedInt32Array = _read_counts(days[day], 0)
		if counts.is_empty() and district_count > 0:
			return false
		_counts[company * window_days + day] = counts
	return true


func _read_more_rivals(raw: Variant) -> bool:
	if raw == null:
		return true
	if not raw is Array or (raw as Array).size() > rival_count - 1:
		return false
	var more: Array = raw
	for index: int in more.size():
		if not _read_days(more[index], index + 2):
			return false
	return true


func _read_owners(raw: Variant) -> bool:
	var owners: PackedInt32Array = _read_counts(raw, rival_owner(rival_count - 1))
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
