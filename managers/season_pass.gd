extends Node
## Pase de temporada (HU-66): cada mes de calendario del jugador es una temporada. Los retos
## diarios y los logros dan puntos; cada nivel tiene un premio en el camino gratis (se cobra
## aquí) y otro en el premium, que se muestra bloqueado hasta que exista la tienda (HU-65).
## Al cambiar de mes los puntos y los premios cobrados vuelven a cero.
##
## Flujo: retos/logros -> add_points -> GameState -> EventBus.season_pass_changed -> escenas.

var _rules: SeasonPassRules = null


func _ready() -> void:
	_rules = SeasonPassRules.from_dict(Config.get_section("season_pass"))
	if _rules == null:
		push_error("La sección season_pass de config/balance.json no es válida.")
	EventBus.challenge_completed.connect(
		func(_challenge: Challenge) -> void:
			add_points(_rules.points_per_challenge if _rules else 0)
	)
	start()


## Partida nueva: temporada de este mes sin puntos.
func start() -> void:
	restore(-1, 0, [] as Array[int])


## Carga el pase de una partida guardada; si la temporada ya pasó, empieza la de este mes.
func restore(season: int, points: int, claimed: Array[int]) -> void:
	GameState.pass_season = season
	GameState.pass_points = maxi(points, 0)
	GameState.pass_claimed = claimed.duplicate()
	_roll_season()
	EventBus.season_pass_changed.emit()


## Reglas del pase (niveles y premios).
func rules() -> SeasonPassRules:
	return _rules


## Mes (1 a 12) de la temporada actual.
func month() -> int:
	_roll_season()
	return SeasonPassRules.month_of(GameState.pass_season)


## Nivel alcanzado en la temporada actual.
func level() -> int:
	_roll_season()
	return 0 if _rules == null else _rules.level_for(GameState.pass_points)


## Puntos que faltan para el siguiente nivel.
func points_to_next() -> int:
	return 0 if _rules == null else _rules.points_to_next(GameState.pass_points)


## Premio del nivel level (gratis o premium), con el dinero según la etapa del jugador.
func reward_for(level_number: int, premium: bool) -> Reward:
	if _rules == null:
		return null
	var reward: Reward = (
		_rules.premium_reward(level_number) if premium else _rules.free_reward(level_number)
	)
	if reward == null:
		return null
	var bonus: float = Config.get_float("season_pass", "stage_bonus")
	return reward.scaled(1.0 + bonus * Progress.stage())


## true si el premio gratis del nivel level ya se cobró en esta temporada.
func is_claimed(level_number: int) -> bool:
	return GameState.pass_claimed.has(level_number)


## true si el premio gratis del nivel level se puede cobrar ahora.
func can_claim(level_number: int) -> bool:
	_roll_season()
	return (
		_rules != null
		and _rules.can_claim(level_number, GameState.pass_points, GameState.pass_claimed)
	)


## true si hay algún premio gratis por cobrar.
func has_unclaimed() -> bool:
	for level_number: int in range(1, level() + 1):
		if can_claim(level_number):
			return true
	return false


## Comando: cobra el premio gratis del nivel level. null si no se puede.
func claim(level_number: int) -> Reward:
	if not can_claim(level_number):
		return null
	var reward: Reward = reward_for(level_number, false)
	GameState.pass_claimed.append(level_number)
	Rewards.grant(reward)
	EventBus.season_pass_changed.emit()
	return reward


## Suma puntos del pase (retos diarios, logros).
func add_points(amount: int) -> void:
	if amount <= 0:
		return
	_roll_season()
	GameState.pass_points += amount
	EventBus.season_pass_changed.emit()


## Si empezó otro mes, empieza una temporada nueva.
func _roll_season() -> void:
	var now: int = SeasonPassRules.season_for_day(Rewards.today())
	if GameState.pass_season == now:
		return
	GameState.pass_season = now
	GameState.pass_points = 0
	GameState.pass_claimed.clear()
