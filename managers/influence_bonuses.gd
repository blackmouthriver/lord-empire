extends UpgradeShop
## Bonos permanentes que se compran con Influencia (HU-63): más pago por viaje, sueldos más
## baratos, más horas offline y más dinero al empezar cada ciudad. Se conservan al vender o
## delegar la ciudad. Árbol en `[prestige.bonuses]`.
##
## Flujo: UpgradePanel -> buy_upgrade() -> UpgradeTree (core) -> GameState.influence ->
## EventBus.influence_changed -> Trips, Fleet, ShopStaff, Offline y Prestige leen los bonos.


func _ready() -> void:
	_load_tree(Config.get_section("prestige").get("bonuses"))
	start()


## Partida nueva: sin bonos.
func start() -> void:
	GameState.prestige_bonuses = {}


## Carga los bonos de una partida guardada (lo usa SaveGame). Niveles raros vuelven a cero.
func restore(levels: Dictionary) -> void:
	GameState.prestige_bonuses = levels.duplicate() if _tree.is_valid_levels(levels) else {}


## Cuánto más se cobra por viaje, del jugador y de los conductores (0,1 = 10 % más).
func fare_bonus() -> float:
	return _tree.bonus(UpgradeTrack.Stat.FARE, GameState.prestige_bonuses)


## Cuánto se paga de sueldos de conductores y gerentes (1 = normal, 0,8 = 20 % menos).
func staff_factor() -> float:
	return maxf(1.0 - _tree.bonus(UpgradeTrack.Stat.STAFF_COST, GameState.prestige_bonuses), 0.0)


## Horas offline que se suman al tope.
func offline_extra_hours() -> float:
	return _tree.bonus(UpgradeTrack.Stat.OFFLINE_HOURS, GameState.prestige_bonuses)


## Dinero extra al empezar una ciudad nueva.
func start_money() -> float:
	return _tree.bonus(UpgradeTrack.Stat.START_MONEY, GameState.prestige_bonuses)


## Texto del botón: el precio va en Influencia.
func cost_text(cost: BigNumber) -> String:
	return tr("PRESTIGE_BONUS_BUY") % roundi(cost.to_float())


func _wallet() -> BigNumber:
	return BigNumber.from_float(GameState.influence)


func _spend(cost: BigNumber) -> bool:
	var amount: int = roundi(cost.to_float())
	if GameState.influence < amount:
		return false
	GameState.influence -= amount
	return true


func _levels() -> Dictionary:
	return GameState.prestige_bonuses


func _bought(_track_id: String, _level: int) -> void:
	EventBus.influence_changed.emit(GameState.influence)


func _growth() -> float:
	return Config.get_float("prestige", "bonus_growth")
