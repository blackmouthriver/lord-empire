extends Node
## Gestor de premios (HU-25): la recompensa diaria con racha y los lingotes, la segunda moneda
## (por ahora solo se gana). Los retos diarios (HU-26) entregan sus premios por aquí.
##
## Flujo: escena -> claim_daily() -> DailyStreak (core) -> GameState -> EventBus -> escenas.
## El día es el del calendario del jugador (reloj y zona horaria del servicio Services.clock).

var _table: DailyRewardTable = null


func _ready() -> void:
	_table = DailyRewardTable.from_dict(Config.get_section("daily_reward"))
	if _table == null:
		push_error("La sección daily_reward de config/balance.json no es válida.")
	start()


## Partida nueva: sin racha y sin lingotes.
func start() -> void:
	restore(-1, 0, 0)


## Carga la racha y los lingotes de una partida guardada (lo usa SaveGame).
func restore(last_day: int, streak: int, gold: int) -> void:
	GameState.daily_streak = DailyStreak.new(last_day, streak)
	GameState.gold_bars = maxi(gold, 0)
	EventBus.gold_changed.emit(GameState.gold_bars)


## Día de calendario de hoy para el jugador.
func today() -> int:
	return Calendar.local_day(Services.clock.now_unix(), Services.clock.utc_offset_s())


## true si hoy se puede reclamar la recompensa diaria.
func can_claim_daily() -> bool:
	return _table != null and GameState.daily_streak.check(today()) == DailyStreak.Check.OK


## true si el reloj del celular está antes del último día reclamado.
func is_clock_back() -> bool:
	return GameState.daily_streak.check(today()) == DailyStreak.Check.CLOCK_BACK


## Días del ciclo de la racha (el último da lingotes).
func cycle_days() -> int:
	return 0 if _table == null else _table.cycle_days()


## Día de la racha que toca hoy (o el que ya se reclamó hoy).
func current_day() -> int:
	return GameState.daily_streak.next_day(today(), cycle_days())


## Premio del día day de la racha en la etapa actual del jugador.
func daily_reward_for(day: int) -> Reward:
	if _table == null:
		return Reward.new()
	return _table.reward_for(day, Progress.stage())


## Comando: reclamar la recompensa de hoy. null si no se puede.
func claim_daily() -> Reward:
	if not can_claim_daily():
		return null
	var day: int = GameState.daily_streak.claim(today(), cycle_days())
	var reward: Reward = daily_reward_for(day)
	grant(reward)
	EventBus.daily_claimed.emit(day)
	return reward


## Entrega un premio: dinero, lingotes y, si trae, una pintura del taxi (HU-66).
func grant(reward: Reward) -> void:
	if reward == null:
		return
	if reward.money > 0.0:
		GameState.add_money(BigNumber.from_float(reward.money))
	if reward.gold > 0:
		GameState.gold_bars += reward.gold
		EventBus.gold_changed.emit(GameState.gold_bars)
	if not reward.paint.is_empty():
		GoldShop.give_paint(reward.paint)


## Lingotes que tiene el jugador.
func gold() -> int:
	return GameState.gold_bars
