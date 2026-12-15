class_name BalanceSim
extends RefCounted
## Simulación de balance: un bot juega muchos días con una estrategia fija y semilla fija,
## usando las mismas reglas que el juego (tablero de pedidos, DriverBrain, pagos, gasolina,
## salario del conductor). Sirve para ver en segundos si la economía está rota.
##
## Estrategia del bot ([balance_sim] en config/balance.json): juega sessions_per_day sesiones
## de session_minutes al día; alquila el taxi más barato y paga su renta; toma el mejor pedido
## con DriverBrain y rinde player_efficiency; tanquea cuando no le alcanza; repara al pasar el
## umbral de desgaste; compra su taxi propio y luego el segundo carro y contrata en cuanto
## tiene el dinero. Fuera de las sesiones el conductor trabaja como máximo
## [economy.offline_max_hours] horas (como las ganancias offline). Durante las sesiones también
## juegan los taxis de Grupo Salgado (HU-23) en el mismo tablero, más a medida que el bot sube
## de nivel; con el juego cerrado el rival no existe.

const DAY_S: float = 86400.0
const HOUR_S: float = 3600.0

var report: BalanceReport = BalanceReport.new()

var _config: Dictionary
var _graph: CityGraph
var _routes: RouteCache
var _stations: Array[int]
var _start_node: int
var _board: OrderBoard
var _now: float = 0.0
var _money: float = 0.0
var _fuel: float = 0.0
var _refuel_left: float = 0.0
var _fuel_blocked: bool = false
var _player: DriverAgent
var _drivers: Array[DriverAgent] = []
var _contracts: Array[DriverContract] = []
var _fleet_cars: int = 0
var _day: int = 0
var _rental: CarSpec = null
var _owns_taxi: bool = false
var _rent_debt: float = 0.0
var _wear: float = 0.0
## Renta de la vivienda inicial (HU-21): el bot se queda en el cuarto.
var _home_rent_per_day: float = 0.0
var _home_debt: float = 0.0
## Nivel y experiencia del bot, para saber cuántos taxis tiene el rival.
var _level: int = 1
var _xp: float = 0.0
var _rival_personality: RivalPersonality = null
var _rivals: Array[DriverAgent] = []
## Clima (HU-24): avanza con el juego activo y cambia calles y pedidos como en el juego.
var _weather_rules: WeatherRules = null
var _weather: WeatherState = null
var _game_time: float = 0.0


func _init(config: Dictionary, graph: CityGraph, start_node: int, stations: Array[int]) -> void:
	_config = config
	_graph = graph
	_routes = RouteCache.new(graph)
	_stations = stations
	_start_node = start_node
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = int(_value("balance_sim", "seed"))
	var rules: OrderRules = OrderRules.from_dict(config.get("orders", {}))
	_board = OrderBoard.new(OrderGenerator.new(graph, rules, rng), rules, 0.0)
	_money = _value("economy", "start_money")
	var cars: Array = []
	var rental_section: Dictionary = config.get("rental", {})
	var rental: Variant = rental_section.get("cars")
	if rental is Array:
		cars = rental
	_rental = CarCatalog.from_list(cars).cheapest()
	var housing: Dictionary = config.get("housing", {})
	var homes: Variant = housing.get("homes")
	var first_home: HomeSpec = HomeCatalog.from_list(homes if homes is Array else []).first()
	_home_rent_per_day = first_home.rent_per_day if first_home != null else 0.0
	_money -= _rental.entry_fee
	_fuel = _value("fuel", "tank_liters")
	_player = _new_agent(start_node, _value("balance_sim", "player_efficiency"))
	# El jugador paga la gasolina al tanquear, no en cada viaje.
	_player.charge_fuel_per_trip = false
	_player.accept_filter = _has_fuel_for
	_player.delivered.connect(func(_net: float) -> void: _on_player_delivered())
	_rival_personality = _load_rival_personality()
	_weather_rules = WeatherRules.from_dict(config.get("weather", {}))
	_game_time = _value("weather", "start_hour") / WeatherRules.HOURS_PER_DAY * _day_s()
	_update_weather()


## Juega days días y devuelve el resumen.
func run(days: int) -> BalanceReport:
	var sessions: int = int(_value("balance_sim", "sessions_per_day"))
	var session_s: float = _value("balance_sim", "session_minutes") * 60.0
	for day: int in days:
		_day = day + 1
		for session: int in sessions:
			var start: float = day * DAY_S + session * DAY_S / sessions
			_away_until(start)
			_play(start + session_s)
		_away_until((day + 1) * DAY_S)
		report.money_by_day.append(_money)
	return report


## Juego activo hasta end_time.
func _play(end_time: float) -> void:
	var step_s: float = _value("balance_sim", "step_s")
	while _now < end_time:
		_step(minf(step_s, end_time - _now), true)


## Juego cerrado hasta end_time: solo el conductor trabaja, con tope de horas offline.
func _away_until(end_time: float) -> void:
	if not _drivers.is_empty():
		var step_s: float = _value("balance_sim", "step_s")
		var stop: float = minf(end_time, _now + _value("economy", "offline_max_hours") * HOUR_S)
		while _now < stop and not _drivers.is_empty():
			_step(minf(step_s, stop - _now), false)
	_now = maxf(_now, end_time)


func _step(seconds: float, active: bool) -> void:
	_now += seconds
	_board.expire(_now)
	_board.try_spawn(_now)
	if active:
		report.active_minutes += seconds / 60.0
		_game_time += seconds
		_update_weather()
		if _weather != null and _weather.raining:
			report.rain_minutes += seconds / 60.0
		_advance_player(seconds)
		_advance_rivals(seconds)
	for index: int in range(_drivers.size() - 1, -1, -1):
		_advance_driver(index, seconds)
	report.max_money = maxf(report.max_money, _money)


func _advance_player(seconds: float) -> void:
	_pay_home_rent(seconds)
	if _refuel_left > 0.0:
		_refuel_left -= seconds
		return
	if not _owns_taxi:
		var charge: RentCharge = CarCatalog.charge_rent(
			_money, _rent_debt, _rental.rent_per_minute, seconds
		)
		_money -= charge.paid
		_rent_debt = charge.debt
		report.rent_paid += charge.paid
	if _player.job == null:
		_maybe_buy()
	_fuel_blocked = false
	_money += _player.advance(seconds, _board, _graph)
	if _fuel_blocked:
		_refuel()


func _advance_driver(index: int, seconds: float) -> void:
	var payroll: PayrollResult = _contracts[index].charge(_money, seconds)
	_money -= payroll.paid
	if payroll.event == PayrollResult.Event.QUIT:
		report.driver_quits += 1
		_drivers.remove_at(index)
		_contracts.remove_at(index)
		return
	_money += _drivers[index].advance(seconds, _board, _graph)


## Compra el taxi propio y después carros con conductor, en cuanto alcanza el dinero. Desde el
## segundo carro guarda una hora de salario de todos los conductores como reserva.
func _maybe_buy() -> void:
	if not _owns_taxi:
		var own_cost: float = _value("own_taxi", "cost")
		if _money >= own_cost and _rent_debt <= 0.0:
			_money -= own_cost
			_owns_taxi = true
			report.own_taxi_minutes = report.active_minutes
		return
	if not FleetRules.can_add_car(_fleet_cars, _garage_cars()):
		return
	var cost: float = _next_car_cost()
	var reserve: float = _value("driver", "salary_per_hour") * _drivers.size()
	if _money < cost + reserve:
		return
	_money -= cost
	_fleet_cars += 1
	_hire()


func _next_car_cost() -> float:
	var base: float = _value("fleet", "second_car_cost")
	var growth: float = _value("fleet", "car_cost_growth")
	return FleetRules.next_car_cost(_fleet_cars, base, growth).to_float()


func _hire() -> void:
	var grace_s: float = _value("driver", "grace_hours") * HOUR_S
	_contracts.append(DriverContract.new(_value("driver", "salary_per_hour"), grace_s))
	var agent: DriverAgent = _new_agent(_start_node, _value("driver", "efficiency"))
	agent.delivered.connect(func(_net: float) -> void: report.driver_trips += 1)
	_drivers.append(agent)
	report.max_drivers = maxi(report.max_drivers, _drivers.size())
	if report.first_hire_day == 0:
		report.first_hire_minutes = report.active_minutes
		report.first_hire_day = _day


## Recalcula el clima y, si cambió, los pesos de las calles y los pedidos (como Weather).
func _update_weather() -> void:
	if _weather_rules == null:
		return
	var now: WeatherState = WeatherState.at(_game_time, _day_s(), _weather_rules)
	if not now.differs_from(_weather):
		_weather = now
		return
	_weather = now
	_graph.apply_street_factors(
		func(street: Street) -> float:
			return now.street_factor(
				_graph.node_grid_position(street.from_id),
				_graph.node_grid_position(street.to_id),
				_weather_rules
			)
	)
	_routes.clear()
	_board.set_conditions(now.order_conditions(_weather_rules))


func _day_s() -> float:
	return _value("housing", "day_minutes") * 60.0


func _pay_home_rent(seconds: float) -> void:
	var day_s: float = _day_s()
	var charge: RentCharge = HomeCatalog.charge_rent(
		_money, _home_debt, _home_rent_per_day, day_s, seconds
	)
	_money -= charge.paid
	_home_debt = charge.debt
	report.home_rent_paid += charge.paid


func _on_player_delivered() -> void:
	report.player_trips += 1
	var xp: Dictionary = _config.get("xp", {})
	var gained: LevelResult = Leveling.add_xp(
		_level, _xp, xp.get("per_trip", 0.0), xp.get("level_base", 1.0), xp.get("level_growth", 1.0)
	)
	_level = gained.level
	_xp = gained.xp
	_wear = WearRules.add(_wear, _rental.wear_per_trip)
	if WearRules.is_risky(_wear, _value("wear", "risk_threshold")):
		_money -= WearRules.repair_cost(_wear, _value("wear", "repair_cost")).to_float()
		_money = maxf(_money, 0.0)
		_wear = 0.0
		report.repairs += 1
	var blocks: int = _player.job.path.size() - 1
	_fuel = FuelRules.burn(_fuel, FuelRules.consumption(blocks, _value("fuel", "per_unit")))


## Filtro del bot: solo toma un pedido si la gasolina alcanza para recogerlo y llevarlo.
## Si no alcanza, lo anota para ir a tanquear.
func _has_fuel_for(pick: DriverPick) -> bool:
	var pickup_blocks: int = pick.pickup.nodes.size() - 1
	var trip_blocks: int = pick.trip.nodes.size() - 1
	var enough: bool = TripRules.is_fuel_enough(
		_fuel, pickup_blocks, trip_blocks, _value("fuel", "per_unit")
	)
	_fuel_blocked = not enough
	return enough


## Va a la gasolinera más cercana, paga y llena el tanque.
func _refuel() -> void:
	var best: Route = null
	for station: int in _stations:
		var route: Route = _routes.find(_player.node, station)
		if route.is_found() and (best == null or route.cost < best.cost):
			best = route
	if best == null:
		return
	var per_unit: float = _value("fuel", "per_unit")
	_fuel = FuelRules.burn(_fuel, FuelRules.consumption(best.nodes.size() - 1, per_unit))
	var tank: float = _value("fuel", "tank_liters")
	_money -= FuelRules.refill_cost(_fuel, tank, _value("fuel", "price_per_liter")).to_float()
	_money = maxf(_money, 0.0)
	_fuel = tank
	_player.place(best.nodes.back())
	_refuel_left = best.cost * _value("taxi", "seconds_per_unit")
	report.refuels += 1


## Taxis del rival según la etapa del bot; cada uno toma pedidos con su personalidad.
func _advance_rivals(seconds: float) -> void:
	if _rival_personality == null:
		return
	var rival: Dictionary = _config.get("rival", {})
	var career: Dictionary = _config.get("career", {})
	var stage: int = Career.stage_for(_level, _int_array(career.get("stage_levels", [])))
	var wanted: int = RivalRules.taxis_for_stage(stage, _int_array(rival.get("taxis_by_stage", [])))
	while _rivals.size() < wanted:
		_rivals.append(_new_rival(int(rival.get("base_node", _start_node))))
	report.max_rival_taxis = maxi(report.max_rival_taxis, _rivals.size())
	for agent: DriverAgent in _rivals:
		agent.advance(seconds, _board, _graph)


func _new_rival(base_node: int) -> DriverAgent:
	var fuel_cost: float = _value("fuel", "per_unit") * _value("fuel", "price_per_liter")
	var settings: Dictionary = _rival_personality.agent_settings(
		_value("taxi", "seconds_per_unit"), fuel_cost
	)
	var agent: DriverAgent = DriverAgent.new(base_node, settings)
	agent.router = _routes.find
	var min_age: float = _value("rival", "min_order_age_s")
	agent.order_filter = func(order: Order) -> bool:
		return _rival_personality.wants(order, _now, min_age)
	agent.delivered.connect(func(_net: float) -> void: report.rival_trips += 1)
	return agent


func _load_rival_personality() -> RivalPersonality:
	var rival: Dictionary = _config.get("rival", {})
	var all: Dictionary = rival.get("personalities", {})
	var id: String = rival.get("personality", "")
	var data: Variant = all.get(id)
	return RivalPersonality.from_dict(id, data) if data is Dictionary else null


static func _int_array(values: Array) -> Array[int]:
	var result: Array[int] = []
	for value: Variant in values:
		if value is int or value is float:
			result.append(int(value))
	return result


func _new_agent(start_node: int, efficiency: float) -> DriverAgent:
	var fuel_cost: float = _value("fuel", "per_unit") * _value("fuel", "price_per_liter")
	var agent: DriverAgent = (
		DriverAgent
		. new(
			start_node,
			{
				"decision_s": _value("driver", "decision_s"),
				"efficiency": efficiency,
				"seconds_per_unit": _value("taxi", "seconds_per_unit"),
				"fuel_cost_per_block": fuel_cost,
				"late_ratio": _value("orders", "late_pay_ratio"),
			}
		)
	)
	agent.router = _routes.find
	return agent


func _value(section: String, key: String) -> float:
	var values: Dictionary = _config.get(section, {})
	return values.get(key, 0.0)


## Cupos de carros del garaje (primer nivel de la sede, HU-49).
func _garage_cars() -> int:
	var section: Dictionary = _config.get("headquarters", {})
	var rules: HeadquartersRules = HeadquartersRules.from_list(section.get("levels", []))
	return rules.max_cars(0) if rules != null else 0
