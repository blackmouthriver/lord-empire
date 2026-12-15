extends Node
## Gestor del taller (HU-20): vende las mejoras del taxi propio según el árbol de
## `[upgrades.taxi]`. Garage aplica los niveles comprados al dar los datos del taxi.
##
## Flujo: escena -> buy_upgrade() -> UpgradeTree (core) -> GameState -> EventBus.

var _tree: UpgradeTree = UpgradeTree.new()


func _ready() -> void:
	var tracks: Array = []
	var stored: Variant = Config.get_section("upgrades").get("taxi")
	if stored is Array:
		tracks = stored
	_tree = UpgradeTree.from_list(tracks)


## Árbol de mejoras del taxi propio.
func tree() -> UpgradeTree:
	return _tree


## Nivel comprado de la rama track_id.
func upgrade_level(track_id: String) -> int:
	return UpgradeTree.level_of(GameState.taxi_upgrades, track_id)


## Precio del próximo nivel de la rama track_id.
func upgrade_cost(track_id: String) -> BigNumber:
	return _tree.next_cost(track_id, GameState.taxi_upgrades, _growth())


## Si se puede mejorar la rama track_id ahora. Solo el taxi propio tiene mejoras.
func check_upgrade(track_id: String) -> UpgradeTree.Check:
	if not GameState.car_owned:
		return UpgradeTree.Check.LOCKED
	return _tree.check(track_id, GameState.taxi_upgrades, GameState.money, _growth())


## Comando: comprar el próximo nivel de la rama track_id. false si no se puede.
func buy_upgrade(track_id: String) -> bool:
	if check_upgrade(track_id) != UpgradeTree.Check.OK:
		return false
	if not GameState.try_spend(upgrade_cost(track_id)):
		return false
	var level: int = upgrade_level(track_id) + 1
	GameState.taxi_upgrades[track_id] = level
	EventBus.taxi_upgraded.emit(track_id, level)
	return true


func _growth() -> float:
	return Config.get_float("economy", "upgrade_cost_growth")
