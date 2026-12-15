extends UpgradeShop
## Gestor del taller (HU-20): vende las mejoras del taxi propio según el árbol de
## `[upgrades.taxi]`. Garage aplica los niveles comprados al dar los datos del taxi.
##
## Flujo: escena -> buy_upgrade() -> UpgradeTree (core) -> GameState -> EventBus.


func _ready() -> void:
	_load_tree(Config.get_section("upgrades").get("taxi"))


## Solo el taxi propio tiene mejoras.
func _is_open() -> bool:
	return GameState.car_owned


func _levels() -> Dictionary:
	return GameState.taxi_upgrades


func _bought(track_id: String, level: int) -> void:
	EventBus.taxi_upgraded.emit(track_id, level)
