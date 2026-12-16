class_name DriverAgent
extends RefCounted
## Un taxi que trabaja solo: cada [driver.decision_s] mira los pedidos, toma el mejor con
## DriverBrain, maneja, entrega y descansa según su rendimiento.
##
## Lo usan el conductor contratado (gestor Fleet), el bot de la simulación de balance y, más
## adelante, las ganancias offline y los rivales de IA, para que todos sigan la misma regla.

## Tomó un pedido del tablero.
signal took_order(order: Order, path: Array[int])
## Entregó un pasajero y dejó net (pago menos gasolina, nunca negativo).
signal delivered(net: float)
## Llegó primero y recogió al pasajero (HU-47); contested si otra empresa iba por él.
signal picked_up(order: Order, contested: bool)
## Llegó a recoger y otra empresa ya se había llevado al pasajero (HU-47).
signal lost_race(order: Order)

## Intersección donde está (o desde donde salió, si va en un trabajo).
var node: int
var job: DriverJob = null
var decide_in: float = 0.0
var deliveries: int = 0
## Ajustes: segundos para decidir, rendimiento (0 a 1), segundos por unidad de ruta,
## gasolina en dinero por cuadra y fracción del pago si llega tarde.
var decision_s: float
var efficiency: float
var seconds_per_unit: float
var fuel_cost_per_block: float
var late_ratio: float
## Si es false, la gasolina se paga aparte (el jugador tanquea) y no se descuenta del pago.
var charge_fuel_per_trip: bool = true
## Opcional: Callable(DriverPick) -> bool para rechazar un pedido (por ejemplo, sin gasolina).
var accept_filter: Callable = Callable()
## Opcional: Callable(desde, hasta) -> Route en lugar de Dijkstra.
var router: Callable = Callable()
## Opcional: Callable(Order) -> bool para no mirar un pedido (por ejemplo, el rival solo mira
## los que llevan un rato en el tablero).
var order_filter: Callable = Callable()
## true si una central de despacho (HU-36) le asigna los pedidos: no elige solo.
var dispatched: bool = false
## Carrera por el pasajero (HU-47): ir por un pedido solo lo marca a nombre de company; lo
## recoge quien llega primero. Con false, tomar un pedido lo quita del tablero (simulaciones).
var race_mode: bool = false
var company: String = ""


func _init(start_node: int, settings: Dictionary) -> void:
	node = start_node
	decision_s = settings.get("decision_s", 0.0)
	efficiency = settings.get("efficiency", 1.0)
	seconds_per_unit = settings.get("seconds_per_unit", 1.0)
	fuel_cost_per_block = settings.get("fuel_cost_per_block", 0.0)
	late_ratio = settings.get("late_ratio", 0.0)


## Avanza seconds de juego tomando pedidos de board. Devuelve el dinero entregado en el paso.
func advance(seconds: float, board: OrderBoard, graph: CityGraph) -> float:
	if job == null:
		decide_in -= seconds
		if decide_in <= 0.0 and not dispatched:
			decide_in = decision_s
			try_take(board, graph)
		return 0.0
	var earned: float = 0.0
	var delivered_now: bool = job.advance(seconds)
	if job.needs_pickup() and not _confirm_pickup(board):
		return 0.0
	if delivered_now:
		earned = net_for(job)
		deliveries += 1
		delivered.emit(earned)
	if job.is_finished():
		node = job.end_node()
		job = null
		decide_in = decision_s
	return earned


## Mira el tablero y toma el mejor pedido. false si no hay uno que convenga.
func try_take(board: OrderBoard, graph: CityGraph) -> bool:
	if board == null:
		return false
	var orders: Array[Order] = []
	for order: Order in board.visible_orders():
		if race_mode and board.is_claimed_by(order.id, company):
			continue
		if not order_filter.is_valid() or order_filter.call(order):
			orders.append(order)
	var pick: DriverPick = DriverBrain.choose(orders, node, graph, fuel_cost_per_block, router)
	return take(pick, board, graph)


## Toma el pedido elegido (por él mismo o por la central). false si es null, no conviene o ya
## no está en el tablero. Con graph, la gasolina se cobra por las cuadras reales del recorrido.
func take(pick: DriverPick, board: OrderBoard, graph: CityGraph = null) -> bool:
	if pick == null or pick.score <= 0.0 or job != null:
		return false
	if accept_filter.is_valid() and not accept_filter.call(pick):
		return false
	var reserved: bool = (
		board.claim(pick.order.id, company) if race_mode else board.remove(pick.order.id)
	)
	if not reserved:
		return false
	var drive_s: float = pick.total_cost() * seconds_per_unit
	var rest_s: float = DriverJob.rest_for(drive_s + decision_s, efficiency)
	job = DriverJob.new(pick.order, pick.path(), drive_s, rest_s)
	if graph != null:
		job.blocks = pick.total_blocks(graph)
	if race_mode:
		job.wait_pickup(pick.pickup.cost * seconds_per_unit)
	took_order.emit(pick.order, pick.path())
	return true


## Al llegar a recoger (HU-47): si el pasajero sigue, lo recoge; si otra empresa se lo llevó,
## queda libre en esa esquina y decide de nuevo. false si perdió la carrera.
func _confirm_pickup(board: OrderBoard) -> bool:
	var order: Order = job.order
	var contested: bool = board != null and board.is_contested(order.id)
	if board != null and board.remove(order.id):
		job.picked = true
		picked_up.emit(order, contested)
		return true
	job = null
	node = order.origin
	decide_in = 0.0
	lost_race.emit(order)
	return false


## Lo que deja un trabajo: el pago (una parte si llegó tarde) menos la gasolina del recorrido.
func net_for(finished: DriverJob) -> float:
	var pay: float = Fare.payout(finished.order.pay, not finished.is_late(), late_ratio).to_float()
	if not charge_fuel_per_trip:
		return pay
	var fuel: float = fuel_cost_per_block * finished.path_blocks()
	return maxf(pay - fuel, 0.0)


## true mientras lleva un pasajero.
func is_busy() -> bool:
	return job != null and job.is_driving()


## Pone al agente quieto en una intersección, sin trabajo.
func place(node_id: int) -> void:
	node = node_id
	job = null
