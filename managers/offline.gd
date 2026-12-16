extends Node
## Gestor de ganancias offline (HU-12): al volver al juego paga lo que el conductor ganó
## mientras no se jugaba, con tope de [economy.offline_max_hours] horas, y lo de los negocios
## con gerente (HU-38), aparte.
##
## Usa la misma simulación que el juego activo (Fleet.work_offline con DriverAgent y un tablero
## de pedidos propio) en pasos de [economy.offline_step_s] segundos.

const HOUR_S: float = 3600.0

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()


## Cambia el azar de los pedidos offline (las pruebas pasan uno con semilla).
func set_rng(rng: RandomNumberGenerator) -> void:
	_rng = rng


## Comando: paga el tiempo entre left_at y now. Devuelve lo que dejó (0 si no hubo nada que
## pagar) y avisa por el EventBus si hubo ganancias.
func catch_up(left_at: float, now: float) -> float:
	var max_hours: float = Config.get_float("economy", "offline_max_hours")
	max_hours += InfluenceBonuses.offline_extra_hours() + GoldShop.extra_offline_hours()
	var max_s: float = max_hours * HOUR_S
	var period: OfflinePeriod = OfflinePeriod.between(left_at, now, max_s)
	if period.clock_rewound:
		push_warning("La hora del celular retrocedió: no se pagan ganancias offline.")
		return 0.0
	if not Fleet.has_driver() and not _has_managers():
		return 0.0
	if not period.is_at_least(Config.get_float("economy", "offline_min_seconds")):
		return 0.0
	var net: float = 0.0
	if Fleet.has_driver():
		net = simulate(left_at, period.seconds, Config.get_float("economy", "offline_step_s"))
	var shops: float = Shops.work_offline(period.seconds)
	EventBus.offline_earned.emit(net, period.seconds, shops)
	return net + shops


## Corre seconds de trabajo del conductor desde start_time en pasos de step_s y devuelve el
## cambio de dinero.
func simulate(start_time: float, seconds: float, step_s: float) -> float:
	var before: float = GameState.money.to_float()
	Fleet.work_offline(start_time, seconds, step_s, _new_board(start_time))
	return GameState.money.to_float() - before


func _has_managers() -> bool:
	for shop_id: String in GameState.shops:
		if not ShopStaff.manager_of(shop_id).is_empty():
			return true
	return false


func _new_board(start_time: float) -> OrderBoard:
	var rules: OrderRules = OrderRules.from_dict(Config.get_section("orders"))
	return OrderBoard.new(OrderGenerator.new(World.city_graph, rules, _rng), rules, start_time)
