extends Node
## Gestor de los negocios comprables (HU-37): comprar, subir de nivel, elegir precio y cobrar
## el ingreso por minuto de juego activo. Con gerente (HU-38) el negocio produce también
## offline. La panadería de la historia sigue en Business.
##
## Flujo: escena -> comando -> Shops -> GameState -> EventBus; sim_ticked -> advance().

## Catálogo de negocios y gerentes (solo lectura para las escenas).
var catalog: ShopCatalog = null
var _rules: ShopRules = null


func _ready() -> void:
	var section: Dictionary = Config.get_section("businesses")
	var list: Variant = section.get("shops", [])
	var managers: Variant = section.get("managers", [])
	catalog = ShopCatalog.from_list(
		list if list is Array else [], managers if managers is Array else []
	)
	_rules = ShopRules.from_dict(section)
	if _rules == null:
		push_error("La sección [businesses] de config no es válida.")
	EventBus.sim_ticked.connect(advance)
	start()


## Partida nueva: sin negocios.
func start() -> void:
	GameState.shops = {}
	GameState.shops_pending_s = 0.0


## Carga los negocios de una partida guardada (lo usa SaveGame). Datos raros vuelven a cero.
func restore(state: Dictionary, pending_s: float) -> void:
	start()
	if _rules != null and catalog.is_valid_state(state, _rules.max_level):
		for shop_id: Variant in state:
			var entry: Dictionary = state[shop_id]
			GameState.shops[str(shop_id)] = {
				"level": int(entry["level"]),
				"price": int(entry["price"]),
				"manager": str(entry.get("manager", "")),
			}
	GameState.shops_pending_s = clampf(pending_s, 0.0, _pay_every_s())


## Reglas de los negocios.
func rules() -> ShopRules:
	return _rules


## true si la etapa del jugador ya abre ese negocio.
func is_unlocked(shop_id: String) -> bool:
	var spec: ShopSpec = catalog.find(shop_id)
	return spec != null and Progress.stage() >= spec.unlock_stage


## Nivel del negocio; 0 si no se ha comprado.
func level(shop_id: String) -> int:
	return int(GameState.shops.get(shop_id, {}).get("level", 0))


## Efecto de los negocios comprados (HU-39): "repair" abarata reparaciones y desgaste, "fuel"
## la gasolina. 0 si no hay.
func effect(effect_name: String) -> float:
	if catalog == null:
		return 0.0
	return catalog.effect(
		GameState.shops, effect_name, Config.get_float("businesses", "max_effect")
	)


## Precio elegido para el negocio.
func price(shop_id: String) -> ShopRules.Price:
	return (
		int(GameState.shops.get(shop_id, {}).get("price", ShopRules.Price.NORMAL))
		as ShopRules.Price
	)


## true si se puede comprar ahora (abierto, sin comprar y con dinero).
func can_buy(shop_id: String) -> bool:
	var spec: ShopSpec = catalog.find(shop_id)
	return (
		spec != null
		and is_unlocked(shop_id)
		and level(shop_id) == 0
		and GameState.money.to_float() >= spec.cost
	)


## Comando: comprar un negocio. false si no se puede.
func buy(shop_id: String) -> bool:
	if not can_buy(shop_id):
		return false
	if not GameState.try_spend(BigNumber.from_float(catalog.find(shop_id).cost)):
		return false
	GameState.shops[shop_id] = {"level": 1, "price": ShopRules.Price.NORMAL, "manager": ""}
	EventBus.shop_bought.emit(shop_id)
	return true


## Precio de subir de nivel; 0 si no se ha comprado.
func upgrade_cost(shop_id: String) -> float:
	var spec: ShopSpec = catalog.find(shop_id)
	if spec == null or level(shop_id) == 0:
		return 0.0
	return _rules.upgrade_cost(spec, level(shop_id))


## true si se puede subir de nivel ahora.
func can_upgrade(shop_id: String) -> bool:
	var current: int = level(shop_id)
	return (
		current > 0
		and current < _rules.max_level
		and GameState.money.to_float() >= upgrade_cost(shop_id)
	)


## Comando: subir un nivel. false si no se puede.
func upgrade(shop_id: String) -> bool:
	if not can_upgrade(shop_id):
		return false
	if not GameState.try_spend(BigNumber.from_float(upgrade_cost(shop_id))):
		return false
	GameState.shops[shop_id]["level"] = level(shop_id) + 1
	EventBus.shop_changed.emit(shop_id)
	return true


## Comando: elegir el precio de un negocio comprado. false si no se ha comprado.
func set_price(shop_id: String, new_price: ShopRules.Price) -> bool:
	if level(shop_id) == 0 or not new_price in ShopRules.Price.values():
		return false
	GameState.shops[shop_id]["price"] = new_price
	EventBus.shop_changed.emit(shop_id)
	return true


## Ingreso por minuto de un negocio con su nivel y precio actuales.
func income_per_minute(shop_id: String) -> float:
	var spec: ShopSpec = catalog.find(shop_id)
	if spec == null:
		return 0.0
	return _rules.income(spec, level(shop_id), price(shop_id), 60.0)


## Avanza seconds de juego: cada pay_every_s cobra lo de todos los negocios.
func advance(seconds: float) -> void:
	if GameState.shops.is_empty() or _rules == null:
		return
	GameState.shops_pending_s += maxf(seconds, 0.0)
	if GameState.shops_pending_s < _pay_every_s():
		return
	var total: float = 0.0
	var reputation: int = 0
	for shop_id: String in GameState.shops:
		var spec: ShopSpec = catalog.find(shop_id)
		total += _rules.income(spec, level(shop_id), price(shop_id), GameState.shops_pending_s)
		reputation += _rules.reputation_delta(price(shop_id))
	GameState.shops_pending_s = 0.0
	GameState.add_money(BigNumber.from_float(total))
	if reputation != 0:
		Trips.change_reputation(clampi(reputation, -1, 1))
	EventBus.shops_paid.emit(total)


## Gerente del negocio; vacío si no tiene.
func manager_of(shop_id: String) -> String:
	return str(GameState.shops.get(shop_id, {}).get("manager", ""))


## true si se puede contratar a ese gerente para ese negocio (comprado, gerente libre, dinero).
func can_hire(shop_id: String, manager_id: String) -> bool:
	var manager: ManagerSpec = catalog.find_manager(manager_id)
	if manager == null or level(shop_id) == 0 or not manager_of(shop_id).is_empty():
		return false
	for other: String in GameState.shops:
		if manager_of(other) == manager_id:
			return false
	return GameState.money.to_float() >= manager.hire_cost


## Comando: contratar un gerente para un negocio. false si no se puede.
func hire_manager(shop_id: String, manager_id: String) -> bool:
	if not can_hire(shop_id, manager_id):
		return false
	var cost: float = catalog.find_manager(manager_id).hire_cost
	if not GameState.try_spend(BigNumber.from_float(cost)):
		return false
	GameState.shops[shop_id]["manager"] = manager_id
	EventBus.shop_changed.emit(shop_id)
	return true


## Comando: despedir al gerente de un negocio. false si no tenía.
func fire_manager(shop_id: String) -> bool:
	if manager_of(shop_id).is_empty():
		return false
	GameState.shops[shop_id]["manager"] = ""
	EventBus.shop_changed.emit(shop_id)
	return true


## Trabajo offline de los negocios con gerente (HU-38): paga seconds de ingreso × habilidad
## menos salarios. Devuelve el cambio de dinero (puede ser negativo).
func work_offline(seconds: float) -> float:
	var net: float = 0.0
	for shop_id: String in GameState.shops:
		var manager: ManagerSpec = catalog.find_manager(manager_of(shop_id))
		if manager == null:
			continue
		var spec: ShopSpec = catalog.find(shop_id)
		net += manager.offline_net(
			_rules.income(spec, level(shop_id), price(shop_id), seconds), seconds
		)
	if net > 0.0:
		GameState.add_money(BigNumber.from_float(net))
	elif net < 0.0:
		var cost: float = minf(-net, GameState.money.to_float())
		GameState.try_spend(BigNumber.from_float(cost))
		net = -cost
	return net


func _pay_every_s() -> float:
	return Config.get_float("businesses", "pay_every_s")
