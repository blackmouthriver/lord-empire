extends Node
## Negocios de las empresas rivales (HU-61): al cerrar cada día de juego, cada empresa rival en
## la calle puede comprar un negocio libre del mapa que ya esté abierto. El jugador se lo puede
## quitar pagando más; si compra la empresa (HU-56), sus negocios pasan a él.
##
## Flujo: city_day_ended -> end_day() -> RivalShopRules (core) -> EventBus;
## escena -> take_over().

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	EventBus.city_day_ended.connect(end_day)
	EventBus.rival_bought.connect(func(company: int, _cars: int) -> void: _hand_over(company))
	start()


## Partida nueva: ningún rival tiene negocios.
func start() -> void:
	GameState.rival_shops.clear()


## Carga lo guardado (lo usa SaveGame): se descartan negocios o empresas que no existen y los
## que ya son del jugador.
func restore(saved: Dictionary) -> void:
	start()
	for key: Variant in saved:
		var shop_id: String = str(key)
		var company: Variant = saved[key]
		if not SaveFields.is_number(company) or Rivals.company(int(company)) == null:
			continue
		if Shops.catalog.find(shop_id) != null and Shops.level(shop_id) == 0:
			GameState.rival_shops[shop_id] = int(company)


## Cambia el azar de las compras (las pruebas pasan uno con semilla).
func set_rng(rng: RandomNumberGenerator) -> void:
	_rng = rng


## Empresa rival dueña del negocio; -1 si no es de un rival.
func owner_of(shop_id: String) -> int:
	return GameState.rival_shops.get(shop_id, -1)


## Precio de quitarle el negocio al rival.
func takeover_cost(shop_id: String) -> float:
	var spec: ShopSpec = Shops.catalog.find(shop_id)
	if spec == null:
		return 0.0
	return RivalShopRules.takeover_cost(
		spec.cost, Config.get_float("rival", "shop_takeover_factor")
	)


## true si se le puede quitar el negocio al rival ahora (es de un rival y alcanza el dinero).
func can_take_over(shop_id: String) -> bool:
	return owner_of(shop_id) >= 0 and GameState.money.to_float() >= takeover_cost(shop_id)


## Comando: quitarle el negocio al rival pagando takeover_cost.
func take_over(shop_id: String) -> bool:
	if not can_take_over(shop_id):
		return false
	if not GameState.try_spend(BigNumber.from_float(takeover_cost(shop_id))):
		return false
	_give_to_player(shop_id)
	return true


## Cierra un día: cada empresa en la calle que no esté vencida puede comprar un negocio libre
## y, según su estilo, quitarle uno a una empresa rival más chica (HU-77).
func end_day() -> void:
	var chance: float = Config.get_float("rival", "shop_buy_chance")
	for index: int in Rivals.companies().size():
		if Hegemony.is_out(index) or Rivals.wanted_taxis(index) == 0:
			continue
		var aggression: float = Rivals.company(index).personality.shop_aggression
		var shop_id: String = RivalShopRules.pick(_free_shops(), chance * aggression, _rng)
		if not shop_id.is_empty():
			GameState.rival_shops[shop_id] = index
			EventBus.rival_bought_shop.emit(shop_id, index)
		_try_steal(index, aggression)


## La empresa index puede quitarle un negocio a una rival con menos parte de la ciudad.
func _try_steal(index: int, aggression: float) -> void:
	var shares: PackedFloat32Array = CityRace.shares()
	var victims: Array[String] = []
	for shop_id: String in GameState.rival_shops:
		var victim: int = GameState.rival_shops[shop_id]
		if victim != index and shares[victim + 1] < shares[index + 1]:
			victims.append(shop_id)
	var chance: float = Config.get_float("rival", "shop_steal_chance") * aggression
	var taken: String = RivalShopRules.pick(victims, chance, _rng)
	if taken.is_empty():
		return
	var previous: int = GameState.rival_shops[taken]
	GameState.rival_shops[taken] = index
	EventBus.rival_took_shop.emit(taken, index, previous)


## Negocios abiertos para la etapa del jugador que nadie tiene, en el orden del catálogo.
func _free_shops() -> Array[String]:
	var free: Array[String] = []
	for spec: ShopSpec in Shops.catalog.shops():
		if Shops.is_unlocked(spec.id) and Shops.level(spec.id) == 0 and owner_of(spec.id) < 0:
			free.append(spec.id)
	return free


## La empresa comprada (HU-56) entrega sus negocios al jugador.
func _hand_over(company: int) -> void:
	for shop_id: String in GameState.rival_shops.keys():
		if GameState.rival_shops[shop_id] == company:
			_give_to_player(shop_id)


func _give_to_player(shop_id: String) -> void:
	GameState.rival_shops.erase(shop_id)
	GameState.shops[shop_id] = {"level": 1, "price": ShopRules.Price.NORMAL, "manager": ""}
	EventBus.shop_bought.emit(shop_id)
