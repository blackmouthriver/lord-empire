extends UpgradeShop
## Gestor de las mejoras de la empresa (HU-31): árbol de `[upgrades.company]` con requisito
## padre. Se abre al contratar el primer conductor. Los pedidos salen más seguido (Weather lo
## suma a las condiciones del tablero), los conductores van más rápido y cobran menos (Fleet).
##
## Flujo: escena -> buy_upgrade() -> UpgradeTree (core) -> GameState -> EventBus -> Fleet/Weather.


func _ready() -> void:
	_load_tree(Config.get_section("upgrades").get("company"))
	start()


## Partida nueva: sin mejoras.
func start() -> void:
	GameState.company_upgrades = {}


## Carga las mejoras de una partida guardada (lo usa SaveGame). Niveles raros vuelven a cero.
func restore(levels: Dictionary) -> void:
	GameState.company_upgrades = levels.duplicate() if _tree.is_valid_levels(levels) else {}
	_apply()


## Cuánto se acorta la espera entre pedidos (1 = normal, 0,7 = 30 % menos).
func dispatch_factor() -> float:
	return 1.0 - _tree.bonus(UpgradeTrack.Stat.DISPATCH, GameState.company_upgrades)


## Cuánto más rápido van los conductores (0,2 = 20 % más).
func driver_speed_bonus() -> float:
	return _tree.bonus(UpgradeTrack.Stat.DRIVER_SPEED, GameState.company_upgrades)


## Cuánto se paga de salario (1 = normal, 0,8 = 20 % menos).
func salary_factor() -> float:
	return 1.0 - _tree.bonus(UpgradeTrack.Stat.SALARY, GameState.company_upgrades)


## Cuánto más rinden los conductores con la central de despacho (HU-36); 0 sin central.
func central_bonus() -> float:
	return _tree.bonus(UpgradeTrack.Stat.CENTRAL, GameState.company_upgrades)


## true si la empresa tiene la central de despacho (HU-36).
func has_central() -> bool:
	return central_bonus() > 0.0


func _is_open() -> bool:
	return GameState.has_hired_before


func _levels() -> Dictionary:
	return GameState.company_upgrades


func _bought(track_id: String, level: int) -> void:
	_apply()
	EventBus.company_upgraded.emit(track_id, level)


## Lleva las mejoras a los pedidos y a los conductores que ya trabajan.
func _apply() -> void:
	Weather.apply_to_board(GameState.order_board)
	Fleet.apply_company()
