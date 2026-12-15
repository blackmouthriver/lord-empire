class_name DailyRewardTable
extends RefCounted
## Premios de cada día de la racha (HU-25), sección "daily_reward" de config/balance.json.
## El dinero crece con la etapa del jugador para que siga valiendo la pena.

## Cuánto más da el dinero por cada etapa (0,5 = +50 % por etapa).
var stage_bonus: float = 0.0

var _days: Array[Reward] = []


## Arma la tabla desde config; null si no hay días o alguno está mal.
static func from_dict(data: Dictionary) -> DailyRewardTable:
	var days: Variant = data.get("days")
	var bonus: Variant = data.get("stage_bonus", 0)
	if not days is Array or not (bonus is float or bonus is int):
		return null
	var table: DailyRewardTable = DailyRewardTable.new()
	table.stage_bonus = maxf(bonus, 0.0)
	var list: Array = days
	for item: Variant in list:
		if not item is Dictionary:
			return null
		var reward: Reward = Reward.from_dict(item)
		if reward == null:
			return null
		table._days.append(reward)
	return table if not table._days.is_empty() else null


## Días del ciclo de la racha.
func cycle_days() -> int:
	return _days.size()


## Premio del día day de la racha (1 a cycle_days) en la etapa stage (0 en adelante).
func reward_for(day: int, stage: int) -> Reward:
	var index: int = clampi(day, 1, cycle_days()) - 1
	return _days[index].scaled(1.0 + stage_bonus * maxi(stage, 0))
