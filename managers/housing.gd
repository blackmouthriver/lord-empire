extends Node
## Gestor de la vivienda (HU-21): dónde vive el personaje, la renta por día de juego, mudarse,
## comprar viviendas y las mejoras de la casa con sus bonos.
##
## Flujo: escena -> move_to()/buy()/buy_upgrade() -> HomeCatalog/UpgradeTree (core) ->
## GameState -> EventBus. La renta se cobra con los ticks de juego activo, como la del taxi.

const SECONDS_PER_MINUTE: float = 60.0

var _catalog: HomeCatalog = HomeCatalog.new()
var _upgrades: UpgradeTree = UpgradeTree.new()


func _ready() -> void:
	var section: Dictionary = Config.get_section("housing")
	_catalog = HomeCatalog.from_list(_array(section.get("homes")))
	_upgrades = UpgradeTree.from_list(_array(section.get("upgrades")))
	EventBus.sim_ticked.connect(_charge_rent)
	start()


## Partida nueva: vive alquilado en la primera vivienda, sin deudas ni mejoras.
func start() -> void:
	var first: HomeSpec = _catalog.first()
	GameState.home_id = first.id if first != null else ""
	GameState.owned_homes.clear()
	GameState.home_rent_debt = 0.0
	GameState.home_upgrades = {}
	EventBus.home_changed.emit(GameState.home_id)


## Carga la vivienda de una partida guardada (lo usa SaveGame). Lo desconocido se descarta.
func restore(home_id: String, owned: Array[String], rent_debt: float, upgrades: Dictionary) -> void:
	start()
	if _catalog.knows_all(home_id, owned):
		GameState.home_id = home_id
		GameState.owned_homes = owned.duplicate()
	GameState.home_rent_debt = maxf(rent_debt, 0.0)
	if _upgrades.is_valid_levels(upgrades):
		GameState.home_upgrades = upgrades.duplicate()
	EventBus.home_changed.emit(GameState.home_id)


## Las viviendas del barrio.
func catalog() -> HomeCatalog:
	return _catalog


## Donde vive ahora.
func current_home() -> HomeSpec:
	return _catalog.find(GameState.home_id)


## true si home_id es suya.
func is_owned(home_id: String) -> bool:
	return GameState.owned_homes.has(home_id)


## Renta por día que paga ahora (0 si vive en una vivienda propia).
func rent_per_day() -> float:
	var home: HomeSpec = current_home()
	if home == null or is_owned(home.id):
		return 0.0
	return home.rent_per_day


## Si se puede mudar a home_id ahora.
func check_move(home_id: String) -> HomeCatalog.MoveCheck:
	return _catalog.check_move(
		home_id,
		GameState.home_id,
		GameState.owned_homes,
		GameState.money.to_float(),
		GameState.home_rent_debt
	)


## Comando: mudarse a home_id. A una alquilada se paga el primer día al entrar.
func move_to(home_id: String) -> bool:
	if check_move(home_id) != HomeCatalog.MoveCheck.OK:
		return false
	if not is_owned(home_id):
		var first_day: BigNumber = BigNumber.from_float(_catalog.find(home_id).rent_per_day)
		if not GameState.try_spend(first_day):
			return false
	GameState.home_id = home_id
	EventBus.home_changed.emit(home_id)
	return true


## Si se puede comprar home_id ahora.
func check_buy(home_id: String) -> HomeCatalog.BuyCheck:
	return _catalog.check_buy(home_id, GameState.owned_homes, GameState.money.to_float())


## Comando: comprar home_id y mudarse a ella. Deja de pagar renta.
func buy(home_id: String) -> bool:
	if check_buy(home_id) != HomeCatalog.BuyCheck.OK:
		return false
	if not GameState.try_spend(BigNumber.from_float(_catalog.find(home_id).buy_cost)):
		return false
	GameState.owned_homes.append(home_id)
	GameState.home_id = home_id
	EventBus.home_bought.emit(home_id)
	EventBus.home_changed.emit(home_id)
	return true


## Árbol de mejoras de la vivienda.
func upgrade_tree() -> UpgradeTree:
	return _upgrades


## Nivel comprado de la mejora track_id.
func upgrade_level(track_id: String) -> int:
	return UpgradeTree.level_of(GameState.home_upgrades, track_id)


## Precio del próximo nivel de la mejora track_id.
func upgrade_cost(track_id: String) -> BigNumber:
	return _upgrades.next_cost(track_id, GameState.home_upgrades, _growth())


## Si se puede comprar el próximo nivel de la mejora track_id.
func check_upgrade(track_id: String) -> UpgradeTree.Check:
	return _upgrades.check(track_id, GameState.home_upgrades, GameState.money, _growth())


## Comando: comprar el próximo nivel de la mejora track_id.
func buy_upgrade(track_id: String) -> bool:
	if check_upgrade(track_id) != UpgradeTree.Check.OK:
		return false
	if not GameState.try_spend(upgrade_cost(track_id)):
		return false
	var level: int = upgrade_level(track_id) + 1
	GameState.home_upgrades[track_id] = level
	EventBus.home_upgraded.emit(track_id, level)
	return true


## Bono de experiencia por viaje de las mejoras (0,1 = 10 % más).
func xp_bonus() -> float:
	return _upgrades.bonus(UpgradeTrack.Stat.XP, GameState.home_upgrades)


## Descuento en reparaciones de las mejoras (0,1 = 10 % menos).
func repair_discount() -> float:
	return _upgrades.bonus(UpgradeTrack.Stat.REPAIR, GameState.home_upgrades)


## Segundos de juego activo que dura un día.
func day_seconds() -> float:
	return Config.get_float("housing", "day_minutes") * SECONDS_PER_MINUTE


func _charge_rent(seconds: float) -> void:
	var charge: RentCharge = HomeCatalog.charge_rent(
		GameState.money.to_float(), GameState.home_rent_debt, rent_per_day(), day_seconds(), seconds
	)
	GameState.home_rent_debt = charge.debt
	if charge.paid > 0.0:
		GameState.try_spend(BigNumber.from_float(charge.paid))


func _growth() -> float:
	return Config.get_float("economy", "upgrade_cost_growth")


static func _array(value: Variant) -> Array:
	return value if value is Array else []
