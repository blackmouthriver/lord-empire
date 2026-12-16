extends Node
## Gestor de la economía del taxi: dinero inicial, gasolina, gasolineras y grúa.
##
## Flujo: escena -> refill()/request_tow() -> FuelRules (core) -> GameState -> EventBus.

const HOUR_S: float = 3600.0


func _ready() -> void:
	start()


## Partida nueva: dinero inicial, tanque lleno, sin grúa gratis usada.
func start() -> void:
	GameState.money = BigNumber.from_float(Config.get_float("economy", "start_money"))
	GameState.stranded = false
	GameState.last_free_tow_at = -INF
	_set_fuel(_tank())
	EventBus.money_changed.emit(GameState.money)


## Carga dinero y gasolina de una partida guardada (lo usa SaveGame).
func restore(money: BigNumber, fuel: float, stranded: bool, last_free_tow_at: float) -> void:
	GameState.money = money
	GameState.last_free_tow_at = last_free_tow_at
	EventBus.money_changed.emit(money)
	_set_fuel(fuel)
	GameState.stranded = stranded
	if stranded:
		EventBus.taxi_out_of_fuel.emit()


## Comando: deja el tanque lleno sin cobrar (un taxi recién alquilado llega lleno).
func fill_tank() -> void:
	GameState.stranded = false
	_set_fuel(_tank())


## Gasta gasolina por distance cuadras recorridas. Si llega a 0, el taxi queda varado.
func consume(distance: float) -> void:
	var liters: float = FuelRules.consumption(distance, Garage.current_spec().fuel_per_unit)
	_set_fuel(FuelRules.burn(GameState.fuel, liters))
	if GameState.fuel <= 0.0 and not GameState.stranded:
		GameState.stranded = true
		EventBus.taxi_out_of_fuel.emit()


## true si el taxi está quieto en una gasolinera.
func is_at_gas_station() -> bool:
	if Driving.is_driving() or GameState.stranded:
		return false
	return World.gas_stations.has(GameState.taxi_node)


## Lo que cuesta llenar el tanque ahora.
func refill_cost() -> BigNumber:
	return FuelRules.refill_cost(
		GameState.fuel,
		_tank(),
		Config.get_float("fuel", "price_per_liter") * (1.0 - Shops.effect("fuel"))
	)


## true si se puede llenar el tanque: en gasolinera, falta gasolina y alcanza el dinero.
func can_refill() -> bool:
	var cost: BigNumber = refill_cost()
	return is_at_gas_station() and not cost.is_zero() and GameState.money.is_greater_or_equal(cost)


## Comando: llenar el tanque pagando lo que falte. false si no se puede.
func refill() -> bool:
	if not can_refill() or not GameState.try_spend(refill_cost()):
		return false
	_set_fuel(_tank())
	return true


## Cómo se puede pedir la grúa ahora.
func tow_option() -> FuelRules.TowOption:
	return FuelRules.tow_option(
		GameState.money,
		Config.get_float("fuel", "tow_cost"),
		GameState.last_free_tow_at,
		Services.clock.now_unix(),
		_tow_cooldown_s()
	)


## Segundos que faltan para la siguiente grúa gratis.
func seconds_until_free_tow() -> float:
	return FuelRules.seconds_until_free_tow(
		GameState.last_free_tow_at, Services.clock.now_unix(), _tow_cooldown_s()
	)


## Comando: llamar la grúa. Lleva el taxi a la gasolinera más cercana con un poco de gasolina.
func request_tow() -> bool:
	if not GameState.stranded:
		return false
	match tow_option():
		FuelRules.TowOption.PAID:
			GameState.try_spend(BigNumber.from_float(Config.get_float("fuel", "tow_cost")))
		FuelRules.TowOption.FREE:
			GameState.last_free_tow_at = Services.clock.now_unix()
		_:
			return false
	var station: int = _nearest_station()
	GameState.stranded = false
	Driving.place_taxi(station)
	_set_fuel(Config.get_float("fuel", "tow_fuel_liters"))
	EventBus.taxi_towed.emit(station)
	return true


func _nearest_station() -> int:
	var best: int = World.taxi_start_node
	var best_distance: float = INF
	for station: int in World.gas_stations:
		var cell: Vector2i = World.city_graph.node_grid_position(station)
		var distance: float = Driving.taxi_position().distance_to(
			World.city_layout.grid_to_world(cell)
		)
		if distance < best_distance:
			best = station
			best_distance = distance
	return best


func _set_fuel(liters: float) -> void:
	GameState.fuel = liters
	EventBus.fuel_changed.emit(liters)


## Litros del tanque del taxi actual.
func tank_liters() -> float:
	return _tank()


func _tank() -> float:
	return Garage.current_spec().tank_liters


func _tow_cooldown_s() -> float:
	return Config.get_float("fuel", "free_tow_cooldown_h") * HOUR_S
