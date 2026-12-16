class_name GoldRules
extends RefCounted
## Reglas de los usos de los lingotes (HU-64): precios de reparar y llenar el tanque al
## instante, de cada hora offline extra (cada una cuesta más, con tope) y de las pinturas del
## taxi (solo cosméticas). Nada de esto da ventaja directa contra los rivales.

var repair_cost: int = 0
var refuel_cost: int = 0
var offline_hour_cost: int = 0
var offline_hour_growth: float = 1.0
var offline_max_extra_hours: int = 0
## Pinturas en el orden de config: id -> {name_key, color, cost}.
var _paints: Dictionary[String, Dictionary] = {}
var _paint_order: Array[String] = []


## Arma las reglas desde la sección `[gold]` de config.
static func from_dict(data: Dictionary) -> GoldRules:
	var rules: GoldRules = GoldRules.new()
	rules.repair_cost = int(data.get("repair_cost", 0))
	rules.refuel_cost = int(data.get("refuel_cost", 0))
	rules.offline_hour_cost = int(data.get("offline_hour_cost", 0))
	rules.offline_hour_growth = float(data.get("offline_hour_growth", 1.0))
	rules.offline_max_extra_hours = int(data.get("offline_max_extra_hours", 0))
	var paints: Variant = data.get("paints", [])
	for raw: Variant in paints if paints is Array else []:
		if raw is Dictionary and str(raw.get("id", "")) != "":
			rules._paints[str(raw["id"])] = raw
			rules._paint_order.append(str(raw["id"]))
	return rules


## Lingotes que cuesta la próxima hora offline si ya se compraron bought; -1 si llegó al tope.
func next_offline_hour_cost(bought: int) -> int:
	if bought >= offline_max_extra_hours:
		return -1
	return roundi(offline_hour_cost * pow(offline_hour_growth, maxi(bought, 0)))


## Ids de las pinturas, en orden.
func paint_ids() -> Array[String]:
	return _paint_order.duplicate()


## true si existe la pintura id.
func has_paint(id: String) -> bool:
	return _paints.has(id)


## Lingotes que cuesta la pintura id (0 si es gratis o no existe).
func paint_cost(id: String) -> int:
	return int(_paints.get(id, {}).get("cost", 0))


## Color de la pintura id; blanco si no existe.
func paint_color(id: String) -> Color:
	return Color.from_string(str(_paints.get(id, {}).get("color", "")), Color.WHITE)


## Clave del nombre de la pintura id.
func paint_name_key(id: String) -> String:
	return str(_paints.get(id, {}).get("name_key", ""))


## Primera pintura de la lista: la de fábrica.
func default_paint() -> String:
	return _paint_order[0] if not _paint_order.is_empty() else ""
