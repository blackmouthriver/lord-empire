extends Node
## Personal de los negocios (HU-38 gerentes, HU-50 empleados): contratar y despedir, y las
## cuentas de cada negocio (ingreso, insumos, salarios y ganancia). Los negocios en sí los
## maneja Shops.
##
## Flujo: escena -> comando -> ShopStaff -> GameState.shops -> EventBus.shop_changed.

const SECONDS_PER_HOUR: float = 3600.0


## Gerente del negocio; vacío si no tiene.
func manager_of(shop_id: String) -> String:
	return str(GameState.shops.get(shop_id, {}).get("manager", ""))


## true si se puede contratar a ese gerente para ese negocio (comprado, gerente libre, dinero).
func can_hire(shop_id: String, manager_id: String) -> bool:
	var manager: ManagerSpec = Shops.catalog.find_manager(manager_id)
	if manager == null or Shops.level(shop_id) == 0 or not manager_of(shop_id).is_empty():
		return false
	for other: String in GameState.shops:
		if manager_of(other) == manager_id:
			return false
	return GameState.money.to_float() >= manager.hire_cost


## Comando: contratar un gerente para un negocio. false si no se puede.
func hire_manager(shop_id: String, manager_id: String) -> bool:
	if not can_hire(shop_id, manager_id):
		return false
	var cost: float = Shops.catalog.find_manager(manager_id).hire_cost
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


## Empleados del negocio (HU-50).
func employees(shop_id: String) -> int:
	return int(GameState.shops.get(shop_id, {}).get("employees", 0))


## true si el negocio es del jugador y le cabe otro empleado.
func can_hire_employee(shop_id: String) -> bool:
	return Shops.level(shop_id) > 0 and employees(shop_id) < Shops.rules().max_employees


## Comando: contratar un empleado. Sube el ingreso y el costo. false si no se puede.
func hire_employee(shop_id: String) -> bool:
	if not can_hire_employee(shop_id):
		return false
	GameState.shops[shop_id]["employees"] = employees(shop_id) + 1
	EventBus.shop_changed.emit(shop_id)
	return true


## Comando: despedir un empleado. false si no tenía.
func fire_employee(shop_id: String) -> bool:
	if employees(shop_id) == 0:
		return false
	GameState.shops[shop_id]["employees"] = employees(shop_id) - 1
	EventBus.shop_changed.emit(shop_id)
	return true


## Cuentas del negocio en seconds de juego: ingreso con la demanda, insumos, empleados, gerente
## y arriendo (with_hour = false: demanda promedio del día, para offline). Vacías si
## el negocio no es del jugador.
func ledger(shop_id: String, seconds: float, with_hour: bool = true) -> ShopLedger:
	var spec: ShopSpec = Shops.catalog.find(shop_id)
	if spec == null or Shops.level(shop_id) == 0:
		return ShopLedger.new()
	var books: ShopLedger = Shops.rules().ledger(
		spec,
		Shops.level(shop_id),
		Shops.price(shop_id),
		employees(shop_id),
		seconds,
		Shops.demand(shop_id, with_hour)
	)
	var manager: ManagerSpec = Shops.catalog.find_manager(manager_of(shop_id))
	if manager != null:
		var hours: float = maxf(seconds, 0.0) / SECONDS_PER_HOUR
		books.manager = manager.salary_per_hour * hours * InfluenceBonuses.staff_factor()
	return books
