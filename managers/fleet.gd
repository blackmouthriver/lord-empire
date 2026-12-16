extends Node
## Gestor de la flotilla (HU-22): comprar carros, contratar y despedir conductores, su trabajo y
## su salario. Avanza con los ticks de la simulación.
##
## Flujo: escena -> buy_car()/hire_driver()/fire_driver() -> core/fleet -> EventBus.
## Cada conductor toma pedidos del mismo tablero que el jugador con DriverAgent.

const HOUR_S: float = 3600.0
## Nombre de la empresa del jugador en la carrera por los pasajeros (HU-47).
const COMPANY: String = "player"

## Mientras se calculan ganancias offline no se avisa de cada viaje.
var _quiet: bool = false
## Momento del tablero mientras se calculan ganancias offline; -1 con el juego abierto.
var _offline_now: float = -1.0
## Rutas ya calculadas, compartidas por todos los conductores.
var _routes: RouteCache = null


func _ready() -> void:
	EventBus.sim_ticked.connect(advance)
	# Con lluvia u hora pico cambian los pesos: las rutas guardadas ya no sirven.
	EventBus.weather_changed.connect(func(_rain: bool, _rush: bool) -> void: _routes.clear())
	# La gasolinera propia (HU-39) abarata la gasolina de los conductores.
	EventBus.shop_bought.connect(func(_id: String) -> void: apply_company())
	start()


## Partida nueva: solo el taxi del jugador y sin conductores.
func start() -> void:
	GameState.fleet_cars = 0
	GameState.has_hired_before = false
	GameState.drivers.clear()
	_routes = RouteCache.new(World.city_graph)


## Carros de la flotilla que se pueden tener como máximo (sin contar el del jugador); los da
## la sede de la empresa (HU-49).
func max_cars() -> int:
	return Headquarters.max_cars()


## Precio del próximo carro: sube con cada carro comprado.
func car_cost() -> BigNumber:
	return FleetRules.next_car_cost(
		GameState.fleet_cars,
		Config.get_float("fleet", "second_car_cost"),
		Config.get_float("fleet", "car_cost_growth")
	)


## true si se puede comprar otro carro ahora: hace falta el taxi propio (HU-19), no pasar del
## máximo y tener el dinero.
func can_buy_car() -> bool:
	return (
		GameState.car_owned
		and FleetRules.can_add_car(GameState.fleet_cars, max_cars())
		and GameState.money.is_greater_or_equal(car_cost())
	)


## Comando: comprar un carro para la flotilla.
func buy_car() -> bool:
	if not can_buy_car() or not GameState.try_spend(car_cost()):
		return false
	GameState.fleet_cars += 1
	EventBus.fleet_car_bought.emit(GameState.fleet_cars)
	return true


## Cuántos conductores hay contratados.
func driver_count() -> int:
	return GameState.drivers.size()


## true si hay al menos un conductor contratado.
func has_driver() -> bool:
	return not GameState.drivers.is_empty()


## true si se puede contratar: hay un carro de la flotilla sin conductor (HU-54: el que maneja
## el taxi del jugador o espera en el garaje no ocupa carro).
func can_hire() -> bool:
	return FleetRules.has_free_car(GameState.fleet_cars, Chauffeur.fleet_drivers())


## Comando: contratar un conductor (HU-52: uno de los candidatos; sin perfil, uno con
## experiencia sin nombre). Empieza en la salida del taxi.
func hire_driver(profile: DriverProfile = null) -> bool:
	if not can_hire():
		return false
	var who: DriverProfile = profile.copy() if profile != null else _default_profile()
	who.tier = Recruiting.tiers().clamp_tier(who.tier)
	_add_driver(_new_contract(), World.taxi_start_node, who)
	var first_time: bool = not GameState.has_hired_before
	GameState.has_hired_before = true
	EventBus.driver_hired.emit(first_time)
	return true


## Comando: despedir al conductor index. Deja de trabajar y de cobrar.
func fire_driver(index: int) -> bool:
	if index < 0 or index >= driver_count():
		return false
	GameState.drivers.remove_at(index)
	EventBus.driver_left.emit(true)
	return true


## Salario por hora de juego de cada conductor.
func salary_per_hour() -> float:
	# Valeria lleva las cuentas (HU-41): salarios un poco más bajos.
	var factor: float = Company.salary_factor() * (1.0 - Family.salary_discount())
	factor *= InfluenceBonuses.staff_factor()
	return Config.get_float("driver", "salary_per_hour") * factor


## true si el conductor index tiene salario sin pagar.
func is_driver_unpaid(index: int) -> bool:
	return _driver(index) != null and _driver(index).contract.is_behind()


## true si el conductor index va manejando con un pasajero.
func is_driver_busy(index: int) -> bool:
	return _driver(index) != null and _driver(index).agent.is_busy()


## Posición del conductor index en el mapa.
func driver_position(index: int) -> Vector2:
	var driver: FleetDriver = _driver(index)
	if driver == null:
		return _node_position(World.taxi_start_node)
	if driver.agent.job == null or driver.walker == null:
		return driver.rest_position
	return driver.walker.position_at(driver.agent.job.driven_seconds() / _seconds_per_unit())


## Ajustes del conductor para DriverAgent, desde config/balance.json.
func driver_settings() -> Dictionary:
	return {
		"decision_s": Config.get_float("driver", "decision_s"),
		"efficiency": _efficiency(),
		"seconds_per_unit": _seconds_per_unit(),
		"fuel_cost_per_block": _fuel_cost_per_block(),
		"late_ratio": Config.get_float("orders", "late_pay_ratio"),
	}


## Avanza seconds de juego: cobra los salarios y mueve el trabajo de cada conductor. board es
## el tablero de pedidos que usan (por omisión el del juego).
func advance(seconds: float, board: OrderBoard = null) -> void:
	var orders: OrderBoard = board if board != null else GameState.order_board
	if Company.has_central():
		_dispatch(orders)
	for index: int in range(driver_count() - 1, -1, -1):
		var driver: FleetDriver = GameState.drivers[index]
		if driver.seat == ChauffeurRules.Seat.RESTING:
			continue
		if not _pay(driver, seconds):
			GameState.drivers.remove_at(index)
			EventBus.driver_left.emit(false)
			continue
		# Taxi dañado (HU-53): el conductor cobra pero no trabaja hasta repararlo.
		if driver.works():
			driver.agent.advance(seconds, orders, World.city_graph)


## Trabajo de los conductores mientras no se jugaba (HU-12): avanza seconds en pasos de step_s
## desde start_time, con su propio tablero de pedidos, sin avisar viaje por viaje. Usa las
## mismas reglas que el juego activo.
func work_offline(start_time: float, seconds: float, step_s: float, board: OrderBoard) -> void:
	_quiet = true
	var elapsed: float = 0.0
	while elapsed < seconds and has_driver():
		var step: float = minf(step_s, seconds - elapsed)
		elapsed += step
		board.expire(start_time + elapsed)
		board.try_spawn(start_time + elapsed)
		_offline_now = start_time + elapsed
		advance(step, board)
	_quiet = false
	_offline_now = -1.0
	for driver: FleetDriver in GameState.drivers:
		driver.walker = null
		driver.rest_position = _node_position(driver.agent.node)


## Lleva las mejoras de la empresa (HU-31, HU-36) a los conductores que ya trabajan:
## velocidad, rendimiento, central de despacho, salario y gasolina (HU-39).
func apply_company() -> void:
	for driver: FleetDriver in GameState.drivers:
		driver.agent.dispatched = Company.has_central()
		driver.agent.fuel_cost_per_block = _fuel_cost_per_block()
		_apply_profile(driver)


## Conductores para guardar (lo usa SaveGame).
func records() -> Array[DriverRecord]:
	var result: Array[DriverRecord] = []
	for driver: FleetDriver in GameState.drivers:
		var contract: DriverContract = driver.contract
		var record: DriverRecord = DriverRecord.new(
			driver.agent.node, contract.debt, contract.unpaid_s, contract.warned
		)
		record.profile = driver.profile.copy()
		record.wears = driver.wears.duplicate()
		record.broken = driver.broken
		record.seat = driver.seat
		result.append(record)
	return result


## Carga la flotilla de una partida guardada (lo usa SaveGame).
func restore(cars: int, hired_before: bool, saved: Array[DriverRecord]) -> void:
	start()
	GameState.fleet_cars = cars
	GameState.has_hired_before = hired_before
	for record: DriverRecord in saved:
		if not Chauffeur.fits(record.seat):
			continue
		var contract: DriverContract = _new_contract()
		var who: DriverProfile = record.profile.copy()
		who.tier = Recruiting.tiers().clamp_tier(who.tier)
		contract.debt = record.debt
		contract.unpaid_s = record.unpaid_s
		contract.warned = record.warned
		_add_driver(contract, record.node, who)
		var added: FleetDriver = GameState.drivers.back()
		if Maintenance.rules().is_valid_wears(record.wears):
			added.wears = record.wears.duplicate()
		added.broken = record.broken
		added.seat = record.seat as ChauffeurRules.Seat
		_apply_profile(added)


## Paga el salario de seconds. false si el conductor renunció por no cobrar.
func _pay(driver: FleetDriver, seconds: float) -> bool:
	var payroll: PayrollResult = driver.contract.charge(GameState.money.to_float(), seconds)
	if payroll.paid > 0.0:
		GameState.try_spend(BigNumber.from_float(payroll.paid))
	if payroll.event == PayrollResult.Event.WARNED:
		EventBus.driver_unpaid.emit()
	return payroll.event != PayrollResult.Event.QUIT


func _new_contract() -> DriverContract:
	var grace_s: float = Config.get_float("driver", "grace_hours") * HOUR_S
	return DriverContract.new(salary_per_hour(), grace_s)


func _add_driver(contract: DriverContract, node_id: int, profile: DriverProfile) -> void:
	var agent: DriverAgent = DriverAgent.new(node_id, driver_settings())
	agent.router = _routes.find
	agent.dispatched = Company.has_central()
	agent.race_mode = true
	agent.company = COMPANY
	# Los pasajeros recurrentes (HU-28) solo viajan con el jugador.
	agent.order_filter = func(order: Order) -> bool: return not order.is_special()
	var driver: FleetDriver = FleetDriver.new(contract, agent)
	driver.profile = profile
	_apply_profile(driver)
	driver.rest_position = _node_position(node_id)
	agent.took_order.connect(_on_agent_took_order.bind(driver))
	agent.delivered.connect(_on_agent_delivered.bind(driver))
	agent.picked_up.connect(_on_agent_picked_up)
	agent.lost_race.connect(_on_agent_lost_race.bind(driver))
	GameState.drivers.append(driver)


func _driver(index: int) -> FleetDriver:
	if index < 0 or index >= driver_count():
		return null
	return GameState.drivers[index]


func _on_agent_took_order(order: Order, path: Array[int], driver: FleetDriver) -> void:
	if _quiet:
		return
	driver.walker = _build_walker(path)
	EventBus.driver_took_order.emit(order)


func _on_agent_delivered(net: float, driver: FleetDriver) -> void:
	var amount: BigNumber = BigNumber.from_float(net * (1.0 + InfluenceBonuses.fare_bonus()))
	GameState.add_money(amount)
	_count_trip(driver)
	if _quiet:
		return
	if driver.walker != null:
		driver.rest_position = driver.walker.position_at(driver.walker.total_cost())
	EventBus.driver_delivered.emit(amount, driver.rest_position)


func _on_agent_picked_up(order: Order, contested: bool) -> void:
	if not _quiet:
		EventBus.order_taken.emit(order, COMPANY, contested)


## Otra empresa llegó primero (HU-47): el conductor queda libre en esa esquina.
func _on_agent_lost_race(order: Order, driver: FleetDriver) -> void:
	driver.walker = null
	driver.rest_position = _node_position(order.origin)


## Central de despacho (HU-36): reparte los pedidos del tablero entre los conductores libres.
func _dispatch(board: OrderBoard) -> void:
	var free: Array[DriverAgent] = []
	var nodes: Array[int] = []
	for driver: FleetDriver in GameState.drivers:
		if driver.agent.job == null and driver.works():
			free.append(driver.agent)
			nodes.append(driver.agent.node)
	if free.is_empty():
		return
	var orders: Array[Order] = []
	for order: Order in board.visible_orders():
		if not order.is_special() and not board.is_claimed_by(order.id, COMPANY):
			orders.append(order)
	var plan: Dictionary[int, Order] = DispatchCenter.assign(
		orders,
		nodes,
		World.city_graph,
		_offline_now if _offline_now >= 0.0 else Services.clock.now_unix(),
		_seconds_per_unit(),
		Config.get_float("dispatch", "urgency_weight")
	)
	for index: int in plan:
		var agent: DriverAgent = free[index]
		var pick: DriverPick = DriverBrain.evaluate(
			plan[index], agent.node, World.city_graph, agent.fuel_cost_per_block, agent.router
		)
		agent.take(pick, board)


## Rendimiento, velocidad y salario del conductor según su nivel (HU-52) y la empresa.
func _apply_profile(driver: FleetDriver) -> void:
	var tiers: DriverTiers = Recruiting.tiers()
	var tier: int = driver.profile.tier
	driver.agent.efficiency = clampf(_efficiency() + tiers.efficiency(tier), 0.05, 1.0)
	var speed: float = 1.0 + Company.driver_speed_bonus() + tiers.speed(tier)
	speed *= Maintenance.speed_factor(driver)
	driver.agent.seconds_per_unit = Config.get_float("taxi", "seconds_per_unit") / speed
	driver.contract.salary_per_hour = salary_per_hour() * tiers.salary_factor(tier)


## Un viaje más en su nivel; con los viajes que pide, sube de nivel y pide más salario.
func _count_trip(driver: FleetDriver) -> void:
	# Offline las piezas se gastan pero el taxi no se daña (no hay nadie para repararlo).
	if Maintenance.after_trip(driver, not _quiet) and not _quiet:
		EventBus.fleet_taxi_broke.emit(GameState.drivers.find(driver))
	driver.profile.trips += 1
	Ratings.rate_fleet_trip(driver.profile.tier)
	var tier: int = Recruiting.tiers().promoted(driver.profile.tier, driver.profile.trips)
	if tier == driver.profile.tier:
		_apply_profile(driver)
		return
	driver.profile.tier = tier
	driver.profile.trips = 0
	_apply_profile(driver)
	if not _quiet:
		EventBus.driver_promoted.emit(driver.profile.name, tier)


func _default_profile() -> DriverProfile:
	return DriverProfile.new("", DriverRecord.DEFAULT_TIER)


func _efficiency() -> float:
	# La central (HU-36), el centro logístico (HU-51) y la vivienda (HU-57) los hacen rendir más.
	var bonus: float = Company.central_bonus() + Shops.effect("dispatch") + HomeLife.fleet_bonus()
	return minf(Config.get_float("driver", "efficiency") + bonus, 1.0)


func _build_walker(path: Array[int]) -> RouteWalker:
	return MapPaths.build_walker(World.city_graph, World.city_layout, path)


func _fuel_cost_per_block() -> float:
	return (
		Config.get_float("fuel", "per_unit")
		* Config.get_float("fuel", "price_per_liter")
		* (1.0 - Shops.effect("fuel"))
	)


func _seconds_per_unit() -> float:
	return Config.get_float("taxi", "seconds_per_unit") / (1.0 + Company.driver_speed_bonus())


func _node_position(node_id: int) -> Vector2:
	return MapPaths.node_position(World.city_graph, World.city_layout, node_id)
