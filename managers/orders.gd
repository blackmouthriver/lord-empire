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


## Vence los pedidos viejos y crea uno nuevo si ya toca.
func update(now: float) -> void:
	var board: OrderBoard = GameState.order_board
	for order: Order in board.expire(now):
		EventBus.order_expired.emit(order)
	var spawned: Order = board.try_spawn(now)
	if spawned != null:
		EventBus.order_spawned.emit(spawned)
