class_name UpgradeTrack
extends RefCounted
## Una rama de un árbol de mejoras: del taxi propio (HU-20: motor, llantas, ahorro, tanque) o de
## la vivienda (HU-21: cama, taller). Cada nivel pide el anterior; la rama puede pedir otra
## rama en nivel 1 o más.

## Qué cambia cada nivel: datos del taxi, bonos de la vivienda (más experiencia por viaje y
## reparaciones más baratas) o de la empresa (HU-31: pedidos más seguidos, conductores más
## rápidos y salarios más bajos) y la central de despacho (HU-36: los conductores rinden más).
## Los bonos de Influencia (HU-63): más pago por viaje, personal más barato, más horas offline
## y dinero extra al empezar una ciudad.
enum Stat {
	SPEED,
	TANK,
	FUEL,
	WEAR,
	XP,
	REPAIR,
	DISPATCH,
	DRIVER_SPEED,
	SALARY,
	CENTRAL,
	FARE,
	STAFF_COST,
	OFFLINE_HOURS,
	START_MONEY,
}

const STAT_NAMES: Dictionary[String, Stat] = {
	"speed": Stat.SPEED,
	"tank": Stat.TANK,
	"fuel": Stat.FUEL,
	"wear": Stat.WEAR,
	"xp": Stat.XP,
	"repair": Stat.REPAIR,
	"dispatch": Stat.DISPATCH,
	"driver_speed": Stat.DRIVER_SPEED,
	"salary": Stat.SALARY,
	"central": Stat.CENTRAL,
	"fare": Stat.FARE,
	"staff_cost": Stat.STAFF_COST,
	"offline_hours": Stat.OFFLINE_HOURS,
	"start_money": Stat.START_MONEY,
}

var id: String = ""
## Clave del texto con el nombre de la mejora.
var name_key: String = ""
var stat: Stat = Stat.SPEED
## Cuánto cambia por nivel: fracción para velocidad, ahorro y desgaste; litros para el tanque.
var step: float = 0.0
var max_level: int = 1
## Precio del nivel 1 antes de subir por las mejoras ya compradas.
var base_cost: float = 0.0
## Rama que hace falta tener en nivel 1 o más; vacío si no pide nada.
var requires: String = ""
## Nivel del jugador que hace falta para comprarla (HU-36: la central pide la etapa 4); 0 si
## no pide.
var min_level: int = 0
## Nivel de la sede de la empresa que hace falta (HU-49: 1 = oficina); 0 si no pide.
var min_hq: int = 0


## Arma la rama desde config; null si falta un dato o no tiene sentido.
static func from_dict(data: Dictionary) -> UpgradeTrack:
	for key: String in ["id", "name_key", "stat"]:
		if not data.get(key) is String:
			return null
	for key: String in ["step", "max_level", "base_cost"]:
		if not (data.get(key) is float or data.get(key) is int):
			return null
	if not STAT_NAMES.has(data["stat"]):
		return null
	var track: UpgradeTrack = UpgradeTrack.new()
	track.id = data["id"]
	track.name_key = data["name_key"]
	track.stat = STAT_NAMES[data["stat"]]
	track.step = data["step"]
	var levels: float = data["max_level"]
	track.max_level = int(levels)
	track.base_cost = data["base_cost"]
	var required: Variant = data.get("requires", "")
	track.requires = required if required is String else ""
	var needed: Variant = data.get("min_level", 0)
	track.min_level = int(needed) if (needed is int or needed is float) else 0
	var hq: Variant = data.get("min_hq", 0)
	track.min_hq = int(hq) if (hq is int or hq is float) else 0
	return track if track.is_valid() else null


## true si los números tienen sentido. Los descuentos (ahorro, desgaste, reparación, espera de
## pedidos y salarios) no pueden llegar a 100 %.
func is_valid() -> bool:
	if id.is_empty() or step <= 0.0 or max_level < 1 or base_cost < 0.0:
		return false
	if min_level < 0 or min_hq < 0:
		return false
	if stat in [Stat.FUEL, Stat.WEAR, Stat.REPAIR, Stat.DISPATCH, Stat.SALARY, Stat.CENTRAL]:
		return step * max_level < 1.0
	return true


## Aplica level niveles de esta rama sobre spec (lo cambia). Los bonos de vivienda no tocan
## el taxi.
func apply(spec: CarSpec, level: int) -> void:
	match stat:
		Stat.SPEED:
			spec.seconds_per_unit /= 1.0 + step * level
		Stat.TANK:
			spec.tank_liters += step * level
		Stat.FUEL:
			spec.fuel_per_unit *= 1.0 - step * level
		Stat.WEAR:
			spec.wear_per_trip *= 1.0 - step * level
		_:
			pass
