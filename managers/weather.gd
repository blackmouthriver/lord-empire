extends Node
## Gestor del mapa vivo (HU-24): reloj del día de juego, lluvia y hora pico. Cambia el peso de
## las calles y cómo salen los pedidos cuando cambia el clima.
##
## Flujo: Simulation (sim_ticked) -> advance() -> WeatherState (core) -> grafo y tablero ->
## EventBus -> escenas. El clima no se guarda: sale del tiempo de juego y la semilla.

var _rules: WeatherRules = null
var _state: WeatherState = null


func _ready() -> void:
	_rules = WeatherRules.from_dict(Config.get_section("weather"))
	if _rules == null:
		push_error("La sección weather de config/balance.json no es válida.")
	EventBus.sim_ticked.connect(advance)
	EventBus.shop_bought.connect(func(_id: String) -> void: apply_to_board(GameState.order_board))
	start()


## Partida nueva: día 0, a la hora [weather.start_hour].
func start() -> void:
	var start_hour: float = Config.get_float("weather", "start_hour")
	restore(start_hour / WeatherRules.HOURS_PER_DAY * day_seconds())


## Carga el tiempo de juego de una partida guardada (lo usa SaveGame).
func restore(game_time_s: float) -> void:
	GameState.game_time_s = maxf(game_time_s, 0.0)
	_state = null
	_refresh()


## Reglas del clima.
func rules() -> WeatherRules:
	return _rules


## Cómo está la ciudad ahora.
func state() -> WeatherState:
	return _state


## Segundos que dura un día de juego (el mismo de la renta de la vivienda).
func day_seconds() -> float:
	return Housing.day_seconds()


## Avanza seconds de juego activo (solo con la partida empezada).
func advance(seconds: float) -> void:
	if not Profile.has_name():
		return
	GameState.game_time_s += maxf(seconds, 0.0)
	_refresh()


## Hora del día como texto HH:MM.
func clock_text() -> String:
	if _state == null:
		return ""
	var minutes: int = int(_state.hour * 60.0)
	return "%02d:%02d" % [minutes / 60, minutes % 60]


## Aplica al tablero de pedidos las condiciones del clima de ahora (lo usa Orders al empezar).
func apply_to_board(board: OrderBoard) -> void:
	if board != null and _state != null and _rules != null:
		var conditions: OrderConditions = _state.order_conditions(_rules)
		# La central de radio de la empresa (HU-31) acorta la espera entre pedidos.
		conditions.spawn_factor *= Company.dispatch_factor()
		# Centro logístico y canal de TV (HU-51): más pedidos.
		conditions.spawn_factor *= 1.0 - Shops.effect("orders")
		# La guerra de precios (HU-33): pedidos más baratos pero más seguidos.
		conditions.spawn_factor *= PriceWars.spawn_factor()
		conditions.pay_factor *= PriceWars.pay_factor()
		board.set_conditions(conditions)


func _refresh() -> void:
	if _rules == null:
		return
	var previous: WeatherState = _state
	_state = WeatherState.at(GameState.game_time_s, day_seconds(), _rules)
	if previous == null or _state.hour < previous.hour or int(_state.hour) != int(previous.hour):
		EventBus.game_hour_changed.emit(_state.hour)
	if previous != null and _state.rain_soon and not previous.rain_soon:
		EventBus.rain_warning.emit()
	if not _state.differs_from(previous):
		return
	World.city_graph.apply_street_factors(_factor_for)
	apply_to_board(GameState.order_board)
	EventBus.weather_changed.emit(_state.raining, _state.rush)


## Vuelve a calcular el peso de las calles (lo usa CityNews cuando cambia el tráfico, HU-60).
func refresh_streets() -> void:
	if _state != null and _rules != null:
		World.city_graph.apply_street_factors(_factor_for)


func _factor_for(street: Street) -> float:
	var graph: CityGraph = World.city_graph
	var weather: float = _state.street_factor(
		graph.node_grid_position(street.from_id), graph.node_grid_position(street.to_id), _rules
	)
	# Tráfico y cierres de las noticias de la ciudad (HU-60).
	return weather * CityNews.street_factor(street)
