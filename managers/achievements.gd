extends Node
## Logros y cofres de etapa (HU-67). Cuenta lo que pasa en el juego (viajes, viajes con lluvia,
## dinero máximo, barrios dominados, conductores, negocios, nivel) y al cumplir un logro paga su
## premio y da puntos del pase. Al pasar de etapa abre el cofre de esa etapa: premio fijo y
## visible, nunca al azar.
##
## Flujo: EventBus -> contadores en GameState -> AchievementRules (core) -> Rewards/SeasonPass
## -> EventBus.achievement_unlocked -> escenas.

var _rules: AchievementRules = null


func _ready() -> void:
	_rules = AchievementRules.from_dict(Config.get_section("achievements"))
	if _rules == null:
		push_error("La sección achievements de config/balance.json no es válida.")
	EventBus.trip_completed.connect(_on_trip_completed)
	EventBus.money_changed.connect(
		func(total: BigNumber) -> void: _raise("max_money", total.to_float())
	)
	EventBus.zone_owner_changed.connect(
		func(_district: int, _owner: int, _previous: int) -> void:
			_raise("districts", _player_districts())
	)
	EventBus.driver_hired.connect(func(_first: bool) -> void: _add("drivers", 1.0))
	EventBus.shop_bought.connect(func(_id: String) -> void: _add("shops", 1.0))
	EventBus.leveled_up.connect(_on_leveled_up)
	start()


## Partida nueva: sin logros.
func start() -> void:
	restore([] as Array[String], {})


## Carga los logros y contadores de una partida guardada.
func restore(done: Array[String], stats: Dictionary) -> void:
	GameState.achievements_done = done.duplicate()
	GameState.achievement_stats = stats.duplicate()


## Reglas (lista de logros y cofres).
func rules() -> AchievementRules:
	return _rules


## true si el logro id ya se cumplió.
func is_done(id: String) -> bool:
	return GameState.achievements_done.has(id)


## Valor actual del contador que mira el logro spec.
func progress(spec: AchievementRules.Spec) -> float:
	return float(GameState.achievement_stats.get(spec.stat, 0.0))


## Premio del cofre de la etapa stage; null si no tiene.
func chest_for(stage: int) -> Reward:
	return null if _rules == null else _rules.stage_chest(stage)


func _on_trip_completed(_trip: Trip, _on_time: bool) -> void:
	_add("trips", 1.0)
	var weather: WeatherState = Weather.state()
	if weather != null and weather.raining:
		_add("rain_trips", 1.0)


func _on_leveled_up(new_level: int, new_stage: bool) -> void:
	_raise("level", float(new_level))
	if not new_stage:
		return
	var stage: int = Progress.stage()
	var chest: Reward = chest_for(stage)
	if chest == null or chest.is_empty():
		return
	Rewards.grant(chest)
	EventBus.stage_chest_opened.emit(stage, chest)


func _add(stat: String, amount: float) -> void:
	_raise(stat, float(GameState.achievement_stats.get(stat, 0.0)) + amount)


## Sube el contador stat a value (nunca lo baja) y revisa los logros.
func _raise(stat: String, value: float) -> void:
	if value <= float(GameState.achievement_stats.get(stat, 0.0)):
		return
	GameState.achievement_stats[stat] = value
	if _rules == null:
		return
	for spec: AchievementRules.Spec in _rules.newly_done(
		GameState.achievement_stats, GameState.achievements_done
	):
		GameState.achievements_done.append(spec.id)
		Rewards.grant(spec.reward)
		SeasonPass.add_points(spec.pass_points)
		EventBus.achievement_unlocked.emit(spec.id)


func _player_districts() -> float:
	var count: int = 0
	for index: int in World.district_map.size():
		if Zones.board().owner(index) == ZoneBoard.Owner.PLAYER:
			count += 1
	return float(count)
