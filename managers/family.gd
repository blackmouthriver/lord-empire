extends Node
## La familia de Mateo (HU-41): doña Rosa, Valeria y el primo Toño ayudan con bonos.
##
## Flujo: escena -> visit_rosa() -> FamilyRules (core) -> EventBus; Progress, Fleet y Garage
## preguntan xp_bonus(), salary_discount() y repair_discount().

const SECONDS_PER_MINUTE: float = 60.0


func _ready() -> void:
	EventBus.sim_ticked.connect(advance)
	start()


## Partida nueva: nunca se ha visitado a doña Rosa.
func start() -> void:
	GameState.rosa_last_visit_day = -1
	GameState.rosa_bonus_left_s = 0.0


## Carga lo guardado (lo usa SaveGame).
func restore(last_visit_day: int, bonus_left_s: float) -> void:
	start()
	GameState.rosa_last_visit_day = maxi(last_visit_day, -1)
	GameState.rosa_bonus_left_s = clampf(bonus_left_s, 0.0, _bonus_seconds())


## true si hoy (día de juego) todavía se puede visitar a doña Rosa.
func can_visit_rosa() -> bool:
	return FamilyRules.can_visit(GameState.rosa_last_visit_day, _today())


## Comando: visitar a doña Rosa. Da su bono de experiencia por un rato.
func visit_rosa() -> bool:
	if not can_visit_rosa():
		return false
	GameState.rosa_last_visit_day = _today()
	GameState.rosa_bonus_left_s = _bonus_seconds()
	EventBus.rosa_visited.emit()
	return true


## Segundos de juego que le quedan al bono de doña Rosa.
func rosa_bonus_left() -> float:
	return GameState.rosa_bonus_left_s


## Experiencia extra de doña Rosa (0,25 = 25 % más) mientras dura su bono.
func xp_bonus() -> float:
	return FamilyRules.rosa_xp_bonus(
		GameState.rosa_bonus_left_s, Config.get_float("family", "rosa_xp_bonus")
	)


## Valeria lleva las cuentas: salarios un poco más bajos.
func salary_discount() -> float:
	return Config.get_float("family", "valeria_salary_discount")


## El primo Toño repara más barato mientras no haya taller mecánico propio.
func repair_discount() -> float:
	return FamilyRules.tono_discount(
		Shops.level("mechanic") > 0, Config.get_float("family", "tono_repair_discount")
	)


## Avanza seconds de juego: se gasta el bono de doña Rosa.
func advance(seconds: float) -> void:
	GameState.rosa_bonus_left_s = maxf(GameState.rosa_bonus_left_s - maxf(seconds, 0.0), 0.0)


func _today() -> int:
	return FamilyRules.day_of(GameState.game_time_s, Housing.day_seconds())


func _bonus_seconds() -> float:
	return Config.get_float("family", "rosa_bonus_minutes") * SECONDS_PER_MINUTE
