extends Node
## Gestor de la sede de la empresa (HU-49): aparece como garaje al contratar el primer conductor
## y sube a oficina, edificio y torre con dinero, nivel del jugador y conductores. Cada nivel da
## más cupos de carros (Fleet) y abre mejoras de la empresa (`min_hq` en `[upgrades.company]`).
##
## Flujo: escena -> upgrade() -> HeadquartersRules (core) -> GameState -> EventBus -> escenas.

var _rules: HeadquartersRules = null


func _ready() -> void:
	_rules = HeadquartersRules.from_list(Config.get_section("headquarters").get("levels", []))
	assert(_rules != null, "[headquarters.levels] mal formado en config/balance.json")
	start()


## Partida nueva: la sede empieza como garaje.
func start() -> void:
	GameState.hq_level = 0


## Carga el nivel de una partida guardada (lo usa SaveGame). Niveles raros vuelven al garaje.
func restore(level: int) -> void:
	GameState.hq_level = level if level == _rules.clamp_level(level) else 0


## Reglas de la sede.
func rules() -> HeadquartersRules:
	return _rules


## true si la empresa ya tiene sede: desde que se contrata el primer conductor.
func is_open() -> bool:
	return GameState.has_hired_before


## Esquina del mapa donde está la sede.
func node() -> int:
	return int(Config.get_float("headquarters", "node"))


## Cupos de carros de la flotilla con la sede actual.
func max_cars() -> int:
	return _rules.max_cars(GameState.hq_level)


## Cupos más altos que puede llegar a tener la flotilla (para revisar guardados).
func highest_max_cars() -> int:
	return _rules.max_cars(_rules.level_count() - 1)


## Si se puede subir la sede ahora.
func check_upgrade() -> HeadquartersRules.Check:
	return _rules.check(
		GameState.hq_level, GameState.money.to_float(), GameState.level, Fleet.driver_count()
	)


## Comando: subir la sede al siguiente nivel. false si no se puede.
func upgrade() -> bool:
	if not is_open() or check_upgrade() != HeadquartersRules.Check.OK:
		return false
	if not GameState.try_spend(BigNumber.from_float(_rules.next_cost(GameState.hq_level))):
		return false
	GameState.hq_level += 1
	EventBus.hq_upgraded.emit(GameState.hq_level)
	return true
