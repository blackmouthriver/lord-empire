class_name UpgradeShop
extends Node
## Base de los gestores que venden un árbol de mejoras (taller del taxi en HU-20, empresa en
## HU-31, bonos de Influencia en HU-63): precio, si se puede comprar y la compra. Cada gestor
## dice de dónde salen sus niveles, en qué moneda cobra, cuándo está abierto y qué avisa al
## comprar. UpgradePanel trabaja con cualquiera.

var _tree: UpgradeTree = UpgradeTree.new()


## Árbol de mejoras que vende.
func tree() -> UpgradeTree:
	return _tree


## Nivel comprado de la rama track_id.
func upgrade_level(track_id: String) -> int:
	return UpgradeTree.level_of(_levels(), track_id)


## Precio del próximo nivel de la rama track_id.
func upgrade_cost(track_id: String) -> BigNumber:
	return _tree.next_cost(track_id, _levels(), _growth())


## Si se puede mejorar la rama track_id ahora.
func check_upgrade(track_id: String) -> UpgradeTree.Check:
	if not _is_open():
		return UpgradeTree.Check.LOCKED
	return _tree.check(
		track_id, _levels(), _wallet(), _growth(), GameState.level, GameState.hq_level
	)


## Comando: comprar el próximo nivel de la rama track_id. false si no se puede.
func buy_upgrade(track_id: String) -> bool:
	if check_upgrade(track_id) != UpgradeTree.Check.OK:
		return false
	if not _spend(upgrade_cost(track_id)):
		return false
	var level: int = upgrade_level(track_id) + 1
	_levels()[track_id] = level
	_bought(track_id, level)
	return true


## Texto del botón para comprar a ese precio (en dinero; los bonos de Influencia lo cambian).
func cost_text(cost: BigNumber) -> String:
	return tr("UPGRADE_BUY") % cost.to_short_string()


## Cuánto se tiene para pagar: dinero salvo que el gestor cobre en otra moneda.
func _wallet() -> BigNumber:
	return GameState.money


## Cobra cost; false si no alcanza.
func _spend(cost: BigNumber) -> bool:
	return GameState.try_spend(cost)


## Arma el árbol con la lista de ramas de config.
func _load_tree(list: Variant) -> void:
	_tree = UpgradeTree.from_list(list if list is Array else [])


## Niveles comprados (el diccionario de GameState que corresponde). Lo define cada gestor.
func _levels() -> Dictionary:
	return {}


## true si ya se pueden comprar mejoras. Lo define cada gestor.
func _is_open() -> bool:
	return true


## Avisa la compra de un nivel. Lo define cada gestor.
func _bought(_track_id: String, _level: int) -> void:
	pass


func _growth() -> float:
	return Config.get_float("economy", "upgrade_cost_growth")
