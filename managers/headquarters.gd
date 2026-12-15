extends Node
## Gestor de la sede de la empresa (HU-49): aparece como garaje al contratar el primer conductor
## y sube a oficina, edificio y torre con dinero, nivel del jugador y conductores. Cada nivel da
## más cupos de carros (Fleet) y abre mejoras de la empresa (`min_hq` en `[upgrades.company]`).
##
## En el capítulo 4 (HU-44) la alcaldía congela la sede (no se puede subir) hasta que el
## abogado la libera.
##
## Flujo: escena -> upgrade() -> HeadquartersRules (core) -> GameState -> EventBus -> escenas.

var _rules: HeadquartersRules = null


func _ready() -> void:
	_rules = HeadquartersRules.from_list(Config.get_section("headquarters").get("levels", []))
	assert(_rules != null, "[headquarters.levels] mal formado en config/balance.json")
	EventBus.chapter_beat_reached.connect(_on_chapter_beat)
	start()


## Partida nueva: la sede empieza como garaje.
func start() -> void:
	GameState.hq_level = 0
	GameState.hq_frozen = false


## Carga el nivel de una partida guardada (lo usa SaveGame). Niveles raros vuelven al garaje.
func restore(level: int, frozen: bool = false) -> void:
	GameState.hq_level = level if level == _rules.clamp_level(level) else 0
	GameState.hq_frozen = frozen


## true si la alcaldía tiene congelada la sede (HU-44): no se puede subir.
func is_frozen() -> bool:
	return GameState.hq_frozen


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
	if not is_open() or is_frozen() or check_upgrade() != HeadquartersRules.Check.OK:
		return false
	if not GameState.try_spend(BigNumber.from_float(_rules.next_cost(GameState.hq_level))):
		return false
	GameState.hq_level += 1
	EventBus.hq_upgraded.emit(GameState.hq_level)
	return true


## Capítulo 4: la denuncia de Salgado congela la sede y el abogado la libera.
func _on_chapter_beat(chapter_index: int, beat_index: int, _lost: float, _reward: Reward) -> void:
	var chapter: Chapter = Chapters.book().chapter(chapter_index)
	if chapter == null or beat_index >= chapter.size():
		return
	var action: String = chapter.beats[beat_index].action
	if action == "hq_freeze" or action == "hq_unfreeze":
		GameState.hq_frozen = action == "hq_freeze"
		EventBus.hq_frozen_changed.emit(GameState.hq_frozen)
