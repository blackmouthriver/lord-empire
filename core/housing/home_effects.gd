class_name HomeEffects
extends RefCounted
## Efectos de dónde vive el personaje (HU-57): vivir cerca de la sede hace rendir más a la
## flotilla (menos tiempo muerto); vivir en un barrio propio sube la reputación cada día y en
## uno de un rival la baja; una casa descuidada (renta sin pagar) baja la reputación y la
## experiencia.

## De quién es el barrio de la vivienda.
enum Area { FREE, MINE, RIVAL }

var near_hq: bool = false
var area: Area = Area.FREE
var neglected: bool = false

## Ajustes de [housing.effects].
var _settings: Dictionary = {}


func _init(p_settings: Dictionary = {}) -> void:
	_settings = p_settings


## Revisa la vivienda en home_cell con la sede en hq_cell (distancia en cuadras, sin
## diagonales), el dueño del barrio y la renta pendiente.
static func evaluate(
	settings: Dictionary, home_cell: Vector2i, hq_cell: Vector2i, p_area: Area, rent_debt: float
) -> HomeEffects:
	var effects: HomeEffects = HomeEffects.new(settings)
	var blocks: int = absi(home_cell.x - hq_cell.x) + absi(home_cell.y - hq_cell.y)
	effects.near_hq = blocks <= int(effects._value("near_hq_blocks"))
	effects.area = p_area
	effects.neglected = rent_debt > 0.0
	return effects


## Bono de rendimiento de la flotilla por vivir cerca de la sede.
func fleet_bonus() -> float:
	return _value("near_hq_fleet_bonus") if near_hq else 0.0


## Reputación que gana (o pierde) cada día de juego.
func reputation_per_day() -> int:
	var total: float = 0.0
	if area == Area.MINE:
		total += _value("own_district_reputation")
	elif area == Area.RIVAL:
		total += _value("rival_district_reputation")
	if neglected:
		total += _value("neglect_reputation")
	return roundi(total)


## Experiencia que se pierde por la casa descuidada (0,1 = 10 % menos).
func xp_penalty() -> float:
	return _value("neglect_xp_penalty") if neglected else 0.0


## true si [housing.effects] trae todos los números.
static func is_valid_settings(settings: Dictionary) -> bool:
	for key: String in [
		"near_hq_blocks",
		"near_hq_fleet_bonus",
		"own_district_reputation",
		"rival_district_reputation",
		"neglect_reputation",
		"neglect_xp_penalty",
	]:
		if not SaveFields.is_number(settings.get(key)):
			return false
	return true


func _value(key: String) -> float:
	var value: Variant = _settings.get(key, 0.0)
	return float(value) if SaveFields.is_number(value) else 0.0
