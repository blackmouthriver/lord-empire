class_name UpgradeTree
extends RefCounted
## Árbol de mejoras (del taxi propio en HU-20, de la vivienda en HU-21): ramas con niveles,
## qué se puede comprar, cuánto cuesta y cómo queda el taxi o cuánto bono da. Los niveles
## comprados son un diccionario id -> nivel.

## Si se puede comprar el próximo nivel de una rama.
enum Check { OK, MAXED, LOCKED, NO_MONEY, UNKNOWN, NEEDS_LEVEL, NEEDS_HQ }

var _tracks: Array[UpgradeTrack] = []


## Arma el árbol desde la lista de config; las ramas mal formadas se ignoran.
static func from_list(list: Array) -> UpgradeTree:
	var tree: UpgradeTree = UpgradeTree.new()
	for item: Variant in list:
		if item is Dictionary:
			var data: Dictionary = item
			var track: UpgradeTrack = UpgradeTrack.from_dict(data)
			if track != null:
				tree._tracks.append(track)
	return tree


## Ramas en el orden de config.
func tracks() -> Array[UpgradeTrack]:
	return _tracks.duplicate()


## Rama por id; null si no existe.
func find(track_id: String) -> UpgradeTrack:
	for track: UpgradeTrack in _tracks:
		if track.id == track_id:
			return track
	return null


## Nivel comprado de una rama (0 si no hay).
static func level_of(levels: Dictionary, track_id: String) -> int:
	var stored: Variant = levels.get(track_id, 0)
	return int(stored) if stored is int or stored is float else 0


## Cuántos niveles se compraron en total.
static func total_levels(levels: Dictionary) -> int:
	var total: int = 0
	for key: Variant in levels:
		total += level_of(levels, str(key))
	return total


## Precio del próximo nivel: base × próximo nivel × growth^(niveles ya comprados en total).
func next_cost(track_id: String, levels: Dictionary, growth: float) -> BigNumber:
	var track: UpgradeTrack = find(track_id)
	if track == null:
		return BigNumber.from_float(0.0)
	var next_level: int = level_of(levels, track_id) + 1
	var factor: float = pow(growth, total_levels(levels))
	return BigNumber.from_float(roundf(track.base_cost * next_level * factor))


## Si se puede comprar el próximo nivel de track_id con money. player_level cuenta para las
## ramas con nivel mínimo (HU-36) y hq_level para las que piden un nivel de sede (HU-49).
func check(
	track_id: String,
	levels: Dictionary,
	money: BigNumber,
	growth: float,
	player_level: int = 0,
	hq_level: int = 0
) -> Check:
	var track: UpgradeTrack = find(track_id)
	if track == null:
		return Check.UNKNOWN
	if level_of(levels, track_id) >= track.max_level:
		return Check.MAXED
	var missing: Check = _missing_requirement(track, levels, player_level, hq_level)
	if missing != Check.OK:
		return missing
	if not money.is_greater_or_equal(next_cost(track_id, levels, growth)):
		return Check.NO_MONEY
	return Check.OK


## Requisito que le falta a la rama (rama padre, nivel del jugador o sede); OK si ninguno.
func _missing_requirement(
	track: UpgradeTrack, levels: Dictionary, player_level: int, hq_level: int
) -> Check:
	if not track.requires.is_empty() and level_of(levels, track.requires) < 1:
		return Check.LOCKED
	if player_level < track.min_level:
		return Check.NEEDS_LEVEL
	if hq_level < track.min_hq:
		return Check.NEEDS_HQ
	return Check.OK


## Copia de base con las mejoras de levels aplicadas.
func apply(base: CarSpec, levels: Dictionary) -> CarSpec:
	var spec: CarSpec = base.copy()
	for track: UpgradeTrack in _tracks:
		track.apply(spec, mini(level_of(levels, track.id), track.max_level))
	return spec


## Suma de step × nivel de las ramas de stat (por ejemplo, 0,1 = 10 % más experiencia).
func bonus(stat: UpgradeTrack.Stat, levels: Dictionary) -> float:
	var total: float = 0.0
	for track: UpgradeTrack in _tracks:
		if track.stat == stat:
			total += track.step * mini(level_of(levels, track.id), track.max_level)
	return total


## Niveles con todas las ramas al máximo (para el tope de gasolina del guardado).
func maxed_levels() -> Dictionary:
	var levels: Dictionary = {}
	for track: UpgradeTrack in _tracks:
		levels[track.id] = track.max_level
	return levels


## true si levels solo tiene ramas conocidas con niveles entre 0 y su máximo.
func is_valid_levels(levels: Dictionary) -> bool:
	for key: Variant in levels:
		var track: UpgradeTrack = find(str(key))
		var stored: Variant = levels[key]
		if track == null or not (stored is int or stored is float):
			return false
		var level: float = stored
		if level < 0.0 or level > track.max_level or level != floorf(level):
			return false
	return true
