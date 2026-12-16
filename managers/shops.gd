extends Node
## Gestor de los negocios comprables (HU-37): comprar, subir de nivel, elegir precio y cobrar
## la ganancia por minuto de juego activo (ingreso menos insumos y salarios, HU-50). Con
## gerente (HU-38) el negocio produce también offline. Gerentes y empleados los maneja
## ShopStaff. La panadería de la historia sigue en Business.
##
## Flujo: escena -> comando -> Shops -> GameState -> EventBus; sim_ticked -> advance().

## Catálogo de negocios y gerentes (solo lectura para las escenas).
var catalog: ShopCatalog = null
var _rules: ShopRules = null
var _demand: ShopDemand = null
## Negocio -> barrio donde está (se calcula una vez).
var _districts: Dictionary[String, int] = {}


func _ready() -> void:
	var section: Dictionary = Config.get_section("businesses")
	var list: Variant = section.get("shops", [])
	var managers: Variant = section.get("managers", [])
	catalog = ShopCatalog.from_list(
		list if list is Array else [], managers if managers is Array else []
	)
	_rules = ShopRules.from_dict(section)
	var demand_data: Variant = section.get("demand", {})
	_demand = ShopDemand.from_dict(demand_data if demand_data is Dictionary else {})
	if _rules == null or _demand == null:
		push_error("La sección [businesses] de config no es válida.")
	EventBus.sim_ticked.connect(advance)
	EventBus.city_day_ended.connect(
		func() -> void: GameState.shop_history.end_day(int(_history_days()))
	)
	start()


## Partida nueva: sin negocios.
func start() -> void:
	GameState.shops = {}
	GameState.shops_pending_s = 0.0
	GameState.shop_history = ShopHistory.new()


## Carga la ganancia por día guardada (lo usa SaveGame).
func restore_history(history: ShopHistory) -> void:
	GameState.shop_history = history if history != null else ShopHistory.new()


## Carga los negocios de una partida guardada (lo usa SaveGame). Datos raros vuelven a cero.
func restore(state: Dictionary, pending_s: float) -> void:
	start()
	if _rules != null and catalog.is_valid_state(state, _rules.max_level, _rules.max_employees):
		for shop_id: Variant in state:
			var entry: Dictionary = state[shop_id]
			GameState.shops[str(shop_id)] = {
				"level": int(entry["level"]),
				"price": int(entry["price"]),
				"manager": str(entry.get("manager", "")),
				"employees": int(entry.get("employees", 0)),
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


## true si se puede comprar ahora (abierto, sin comprar, no es de un rival y con dinero).
func can_buy(shop_id: String) -> bool:
	var spec: ShopSpec = catalog.find(shop_id)
	return (
		spec != null
		and is_unlocked(shop_id)
		and level(shop_id) == 0
		and RivalShops.owner_of(shop_id) < 0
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


## Ingreso por minuto de un negocio con su nivel, precio y empleados actuales (antes de costos).
func income_per_minute(shop_id: String) -> float:
	var spec: ShopSpec = catalog.find(shop_id)
	if spec == null:
		return 0.0
	return _rules.income(
		spec, level(shop_id), price(shop_id), 60.0, ShopStaff.employees(shop_id), demand(shop_id)
	)


## Reglas de la demanda (HU-80).
func demand_rules() -> ShopDemand:
	return _demand


## Demanda del negocio ahora (HU-80): barrio × competencia × hora × noticias. Con
## with_hour = false usa el promedio del día (para el trabajo offline).
func demand(shop_id: String, with_hour: bool = true) -> float:
	var parts: Dictionary = demand_parts(shop_id, with_hour)
	return parts["turf"] * parts["competition"] * parts["hour"] * parts["news"]


## Cada parte de la demanda del negocio, para mostrarla: "turf", "competition", "hour" y "news"
## (factores) y "competitors" (negocios rivales en su barrio).
func demand_parts(shop_id: String, with_hour: bool = true) -> Dictionary:
	var spec: ShopSpec = catalog.find(shop_id)
	var parts: Dictionary = {
		"turf": 1.0, "competition": 1.0, "hour": 1.0, "news": 1.0, "competitors": 0
	}
	if spec == null or _demand == null:
		return parts
	var district: int = _district_of(shop_id)
	parts["turf"] = _demand.turf_factor(_turf(district))
	parts["competitors"] = _competitors(shop_id)
	parts["competition"] = _demand.competition_factor(parts["competitors"], price(shop_id))
	parts["hour"] = (
		_demand.hour_factor(spec.peak, Weather.state().hour)
		if with_hour
		else _demand.day_factor(spec.peak)
	)
	parts["news"] = _demand.news_factor(district >= 0 and CityNews.is_protest(district))
	return parts


## Barrio donde está el negocio; DistrictMap.NO_DISTRICT si no sale en el mapa.
func _district_of(shop_id: String) -> int:
	if _districts.has(shop_id):
		return _districts[shop_id]
	var spec: ShopSpec = catalog.find(shop_id)
	var district: int = DistrictMap.NO_DISTRICT
	if spec != null and World.city_graph.has_node(spec.node):
		district = World.district_map.index_at(World.city_graph.node_position(spec.node))
	_districts[shop_id] = district
	return district


## Negocios de empresas rivales en el mismo barrio (la competencia).
func _competitors(shop_id: String) -> int:
	var district: int = _district_of(shop_id)
	if district == DistrictMap.NO_DISTRICT:
		return 0
	var count: int = 0
	for other: String in GameState.rival_shops:
		if other != shop_id and _district_of(other) == district:
			count += 1
	return count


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
		# Un negocio cerrado por denuncia (HU-42) no gana ni cobra estos días.
		if Tricks.is_closed(shop_id):
			continue
		var net: float = ShopStaff.ledger(shop_id, GameState.shops_pending_s).net()
		GameState.shop_history.add(shop_id, net)
		total += net
		reputation += _rules.reputation_delta(price(shop_id))
	# Radio y canal de TV propios (HU-51) suben la reputación en cada cobro.
	if effect("reputation") > 0.0:
		reputation += 1
	GameState.shops_pending_s = 0.0
	_pay(total)
	if reputation != 0:
		Trips.change_reputation(clampi(reputation, -1, 1))
	EventBus.shops_paid.emit(total)


## Trabajo offline de los negocios con gerente (HU-38): paga seconds de ganancia × habilidad
## menos el salario del gerente. Devuelve el cambio de dinero (puede ser negativo).
func work_offline(seconds: float) -> float:
	var net: float = 0.0
	for shop_id: String in GameState.shops:
		var manager: ManagerSpec = catalog.find_manager(ShopStaff.manager_of(shop_id))
		if manager == null or Tricks.is_closed(shop_id):
			continue
		var books: ShopLedger = ShopStaff.ledger(shop_id, seconds, false)
		# offline_net ya descuenta el salario del gerente.
		net += manager.offline_net(books.net() + books.manager, seconds)
	return _pay(net)


## Suma net al dinero; si es negativo cobra hasta lo que haya. Devuelve lo que cambió.
func _pay(net: float) -> float:
	if net > 0.0:
		GameState.add_money(BigNumber.from_float(net))
		return net
	var cost: float = minf(-net, GameState.money.to_float())
	if cost > 0.0:
		GameState.try_spend(BigNumber.from_float(cost))
	return -cost


func _turf(district: int) -> ShopDemand.Turf:
	var owner_value: int = Zones.board().owner(district)
	if owner_value == ZoneBoard.Owner.PLAYER:
		return ShopDemand.Turf.PLAYER
	if ZoneBoard.rival_of(owner_value) >= 0:
		return ShopDemand.Turf.RIVAL
	return ShopDemand.Turf.FREE


func _history_days() -> float:
	return Config.get_float("businesses", "history_days")


func _pay_every_s() -> float:
	return Config.get_float("businesses", "pay_every_s")
