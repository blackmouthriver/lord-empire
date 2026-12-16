extends Node
## Gestor de pedidos: crea y vence pedidos con el reloj del juego y avisa por el EventBus.

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	start(_rng)
	EventBus.player_named.connect(func(_player_name: String) -> void: start(_rng))


## Los pedidos solo llegan cuando la partida empezó (el jugador ya eligió nombre).
func _process(_delta: float) -> void:
	if Profile.has_name():
		update(Services.clock.now_unix())


## Empieza un tablero vacío con ese generador de azar (las pruebas pasan uno con semilla).
func start(rng: RandomNumberGenerator) -> void:
	var rules: OrderRules = OrderRules.from_dict(Config.get_section("orders"))
	var generator: OrderGenerator = OrderGenerator.new(World.city_graph, rules, rng)
	GameState.order_board = OrderBoard.new(generator, rules, Services.clock.now_unix())
	Weather.apply_to_board(GameState.order_board)


## Comando: company recoge al pasajero del pedido (HU-47). Lo quita del tablero y avisa con
## order_taken. false si ya no estaba (otra empresa llegó primero).
func take(order_id: int, company: String) -> bool:
	var board: OrderBoard = GameState.order_board
	var order: Order = board.find(order_id)
	if order == null:
		return false
	var contested: bool = board.is_contested(order_id)
	board.remove(order_id)
	EventBus.order_taken.emit(order, company, contested)
	return true


## Vence los pedidos viejos y crea uno nuevo si ya toca.
func update(now: float) -> void:
	var board: OrderBoard = GameState.order_board
	board.set_focus(Driving.current_node())
	for order: Order in board.expire(now):
		EventBus.order_expired.emit(order)
	var spawned: Order = board.try_spawn(now)
	if spawned != null:
		EventBus.order_spawned.emit(spawned)
