extends Node
## Gestor de los negocios (HU-32): por ahora la panadería de la hermana. La abre y la quema la
## historia (acciones de los momentos de capítulo); deja dinero por minuto de juego activo y,
## tras el incendio, espera que el jugador elija seguro o préstamo.
##
## Flujo: chapter_beat_reached -> Business -> GameState -> EventBus; escena -> choose().

var _rules: BakeryRules = null


func _ready() -> void:
	_rules = BakeryRules.from_dict(Config.get_section("bakery"))
	if _rules == null:
		push_error("La sección [bakery] de config no es válida.")
	EventBus.chapter_beat_reached.connect(_on_chapter_beat)
	EventBus.sim_ticked.connect(advance)
	start()


## Partida nueva: sin negocios.
func start() -> void:
	restore(BakeryRules.State.NONE, 0.0, 0.0)


## Carga la panadería de una partida guardada (lo usa SaveGame). Datos raros vuelven a cero.
func restore(state: int, loan_left: float, pending_s: float) -> void:
	var valid: bool = state in BakeryRules.State.values() and loan_left >= 0.0 and pending_s >= 0.0
	GameState.bakery_state = state if valid else BakeryRules.State.NONE
	GameState.bakery_loan_left = loan_left if valid else 0.0
	GameState.bakery_pending_s = pending_s if valid else 0.0


## Reglas de la panadería.
func rules() -> BakeryRules:
	return _rules


## true si la panadería se quemó y falta elegir cómo reconstruirla.
func is_waiting_choice() -> bool:
	return GameState.bakery_state == BakeryRules.State.BURNED


## true si alcanza el dinero para usar el seguro.
func can_use_insurance() -> bool:
	return _rules != null and GameState.money.to_float() >= _rules.insurance_cost


## Comando: reconstruir con seguro (paga ya) o préstamo (paga después). false si no se puede.
func choose(choice: BakeryRules.Choice) -> bool:
	if not is_waiting_choice() or _rules == null:
		return false
	if choice == BakeryRules.Choice.INSURANCE:
		if not GameState.try_spend(BigNumber.from_float(_rules.insurance_cost)):
			return false
	else:
		GameState.bakery_loan_left = _rules.loan_repay
	GameState.bakery_state = BakeryRules.State.OPEN
	GameState.bakery_pending_s = 0.0
	EventBus.bakery_changed.emit(GameState.bakery_state)
	return true


## Avanza seconds de juego: con la panadería abierta, paga lo acumulado cada pay_every_s
## (más si su barrio es del jugador, HU-35).
func advance(seconds: float) -> void:
	if _rules == null or GameState.bakery_state != BakeryRules.State.OPEN:
		return
	GameState.bakery_pending_s += maxf(seconds, 0.0)
	if GameState.bakery_pending_s < _rules.pay_every_s:
		return
	var amount: float = _rules.income(GameState.bakery_pending_s) * Zones.bakery_factor()
	GameState.bakery_pending_s = 0.0
	var had_loan: bool = GameState.bakery_loan_left > 0.0
	var parts: Array[float] = BakeryRules.split(
		amount, GameState.bakery_loan_left, _rules.loan_share
	)
	GameState.bakery_loan_left -= parts[1]
	GameState.add_money(BigNumber.from_float(parts[0]))
	EventBus.bakery_paid.emit(parts[0], had_loan and GameState.bakery_loan_left <= 0.0)


func _on_chapter_beat(chapter_index: int, beat_index: int, _lost: float, _reward: Reward) -> void:
	var chapter: Chapter = Chapters.book().chapter(chapter_index)
	if chapter == null or beat_index >= chapter.size():
		return
	match chapter.beats[beat_index].action:
		"bakery_open":
			GameState.bakery_state = BakeryRules.State.OPEN
		"bakery_fire":
			GameState.bakery_state = BakeryRules.State.BURNED
		_:
			return
	GameState.bakery_pending_s = 0.0
	EventBus.bakery_changed.emit(GameState.bakery_state)
