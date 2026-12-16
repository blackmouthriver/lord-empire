class_name Reward
extends RefCounted
## Un premio: dinero, lingotes (segunda moneda) y, a veces, una pintura del taxi (cosmético,
## HU-66).

var money: float = 0.0
var gold: int = 0
## Id de la pintura que regala; vacío si no regala ninguna.
var paint: String = ""


func _init(p_money: float = 0.0, p_gold: int = 0) -> void:
	money = maxf(p_money, 0.0)
	gold = maxi(p_gold, 0)


## Arma el premio desde config ({"money": n, "gold": n, "paint": id opcional}); null si los datos no son números.
static func from_dict(data: Dictionary) -> Reward:
	var money_value: Variant = data.get("money", 0)
	var gold_value: Variant = data.get("gold", 0)
	if not (money_value is float or money_value is int):
		return null
	if not (gold_value is float or gold_value is int):
		return null
	var gold_number: float = gold_value
	var result: Reward = Reward.new(money_value, int(gold_number))
	var paint_value: Variant = data.get("paint", "")
	if paint_value is String:
		result.paint = paint_value
	return result


## El mismo premio con el dinero multiplicado (los lingotes no cambian).
func scaled(money_factor: float) -> Reward:
	var result: Reward = Reward.new(roundf(money * maxf(money_factor, 0.0)), gold)
	result.paint = paint
	return result


## true si no da nada.
func is_empty() -> bool:
	return money <= 0.0 and gold <= 0 and paint.is_empty()
