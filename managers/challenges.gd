extends Node
## Gestor de los retos diarios (HU-26): tres retos por día de calendario, elegidos con la
## semilla del día, que avanzan con lo que pasa en el juego y se cobran con Rewards.
##
## Flujo: EventBus (viajes, pagos, rival) -> record() -> Challenge (core) -> EventBus ->
## escenas; escena -> claim() -> Rewards.grant().

var _catalog: ChallengeCatalog = null


func _ready() -> void:
	var section: Dictionary = Config.get_section("challenges")
	var list: Variant = section.get("list")
	_catalog = ChallengeCatalog.from_list(list if list is Array else [])
	if _catalog == null:
		push_error("La sección challenges de config/balance.json no es válida.")
	EventBus.trip_completed.connect(_on_trip_completed)
	EventBus.trip_paid.connect(
		func(amount: BigNumber, _at: Vector2) -> void:
			record(ChallengeSpec.Kind.EARN, int(amount.to_float()))
	)
	EventBus.driver_delivered.connect(
		func(_amount: BigNumber, _at: Vector2) -> void: record(ChallengeSpec.Kind.DRIVER_TRIPS, 1)
	)
	EventBus.rival_score_changed.connect(
		func(mine: int, theirs: int) -> void:
			record_at_least(ChallengeSpec.Kind.BEAT_RIVAL, mine - theirs)
	)
	start()


## Partida nueva: los retos se eligen la primera vez que se piden.
func start() -> void:
	GameState.challenges_day = -1
	GameState.challenges.clear()


## Carga los retos de una partida guardada (lo usa SaveGame). Si son de otro día o no sirven,
## se eligen de nuevo al pedirlos.
func restore(day: int, saved: Array[Dictionary]) -> void:
	start()
	if _catalog == null:
		return
	for data: Dictionary in saved:
		var challenge: Challenge = _catalog.restore(data)
		if challenge == null:
			start()
			return
		GameState.challenges.append(challenge)
	GameState.challenges_day = day


## Retos de hoy (los elige si cambió el día).
func today_list() -> Array[Challenge]:
	_ensure_today()
	return GameState.challenges


## Premio del reto en la etapa actual del jugador.
func reward_for(challenge: Challenge) -> Reward:
	var bonus: float = Config.get_float("challenges", "stage_bonus")
	return challenge.spec.reward.scaled(1.0 + bonus * Progress.stage())


## true si hay algún reto cumplido sin cobrar.
func has_unclaimed() -> bool:
	for challenge: Challenge in today_list():
		if challenge.is_done() and not challenge.claimed:
			return true
	return false


## Comando: cobrar el reto index de hoy. null si no está cumplido o ya se cobró.
func claim(index: int) -> Reward:
	var list: Array[Challenge] = today_list()
	if index < 0 or index >= list.size():
		return null
	var challenge: Challenge = list[index]
	if not challenge.is_done() or challenge.claimed:
		return null
	challenge.claimed = true
	var reward: Reward = reward_for(challenge)
	Rewards.grant(reward)
	EventBus.challenges_changed.emit()
	return reward


## Suma amount a los retos de hoy del tipo kind.
func record(kind: ChallengeSpec.Kind, amount: int) -> void:
	_update(kind, func(challenge: Challenge) -> bool: return challenge.add(amount))


## Sube a value los retos de hoy del tipo kind (sin bajar nunca).
func record_at_least(kind: ChallengeSpec.Kind, value: int) -> void:
	_update(kind, func(challenge: Challenge) -> bool: return challenge.set_at_least(value))


func _update(kind: ChallengeSpec.Kind, change: Callable) -> void:
	var changed: bool = false
	for challenge: Challenge in today_list():
		if challenge.spec.kind != kind or challenge.claimed:
			continue
		var was_done: bool = challenge.is_done()
		if change.call(challenge):
			changed = true
			if challenge.is_done() and not was_done:
				EventBus.challenge_completed.emit(challenge)
	if changed:
		EventBus.challenges_changed.emit()


func _on_trip_completed(_trip: Trip, on_time: bool) -> void:
	record(ChallengeSpec.Kind.TRIPS, 1)
	if on_time:
		record(ChallengeSpec.Kind.ON_TIME_TRIPS, 1)
	var weather: WeatherState = Weather.state()
	if weather != null and weather.raining:
		record(ChallengeSpec.Kind.RAIN_TRIPS, 1)


func _ensure_today() -> void:
	var today: int = Rewards.today()
	if _catalog == null or GameState.challenges_day == today:
		return
	var excluded: Array[ChallengeSpec.Kind] = []
	if not Fleet.has_driver():
		excluded.append(ChallengeSpec.Kind.DRIVER_TRIPS)
	var bonus: float = Config.get_float("challenges", "stage_bonus")
	GameState.challenges = _catalog.pick(
		today,
		int(Config.get_float("challenges", "seed")),
		int(Config.get_float("challenges", "per_day")),
		excluded,
		1.0 + bonus * Progress.stage()
	)
	GameState.challenges_day = today
	EventBus.challenges_changed.emit()
