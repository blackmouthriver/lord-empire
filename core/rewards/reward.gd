class_name Reward
extends RefCounted
## Un premio: dinero y lingotes (segunda moneda, que por ahora solo se gana).

var money: float = 0.0
var gold: int = 0


func _init(p_money: float = 0.0, p_gold: int = 0) -> void:
	money = maxf(p_money, 0.0)
	gold = maxi(p_gold, 0)


## Arma el premio desde config ({"money": n, "gold": n}); null si los datos no son números.
static func from_dict(data: Dictionary) -> Reward:
	var money_value: Variant = data.get("money", 0)
	var gold_value: Variant = data.get("gold", 0)
	if not (money_value is float or money_value is int):
		return null
	if not (gold_value is float or gold_value is int):
		return null
	var gold_number: float = gold_value
	return Reward.new(money_value, int(gold_number))


## El mismo premio con el dinero multiplicado (los lingotes no cambian).
func scaled(money_factor: float) -> Reward:
	return Reward.new(roundf(money * maxf(money_factor, 0.0)), gold)


## true si no da nada.
func is_empty() -> bool:
	return money <= 0.0 and gold <= 0
