class_name FleetRoutesLayer
extends Node2D
## Rutas de los taxis de la flotilla y de los rivales (HU-46): lo que les falta de camino, el
## punto donde recogen (círculo, hasta que lo recogen) y el destino (cuadrado). Cada empresa
## con su color. Se muestra u oculta con el botón Rutas. Arte de relleno.

const LINE_WIDTH: float = 10.0
const LINE_ALPHA: float = 0.55
const PICKUP_RADIUS: float = 22.0
const PICKUP_WIDTH: float = 5.0
const DESTINATION_SIZE: Vector2 = Vector2(30.0, 30.0)
const NO_INDEX: int = -1


func _ready() -> void:
	EventBus.routes_view_toggled.connect(func(show_it: bool) -> void: visible = show_it)


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


func _draw() -> void:
	for driver: FleetDriver in GameState.drivers:
		_draw_job(driver.agent, driver.walker, DriverTaxiView.BODY_COLOR)
	for index: int in GameState.rival_taxis.size():
		var taxi: RivalTaxi = GameState.rival_taxis[index]
		_draw_job(taxi.agent, taxi.walker, Rivals.taxi_color(index))


func _draw_job(agent: DriverAgent, walker: RouteWalker, color: Color) -> void:
	if agent.job == null or walker == null or not agent.job.is_driving():
		return
	var progress: float = agent.job.driven_seconds() / maxf(agent.seconds_per_unit, 0.001)
	var line_color: Color = color
	line_color.a = LINE_ALPHA
	var rest: PackedVector2Array = walker.remaining_points(progress)
	if rest.size() >= 2:
		draw_polyline(rest, line_color, LINE_WIDTH, true)
	var order: Order = agent.job.order
	var pickup_index: int = agent.job.path.find(order.origin)
	if pickup_index != NO_INDEX and progress < walker.cost_to_point(pickup_index):
		draw_arc(_node_position(order.origin), PICKUP_RADIUS, 0.0, TAU, 24, color, PICKUP_WIDTH)
	var target: Vector2 = _node_position(order.destination)
	draw_rect(Rect2(target - DESTINATION_SIZE / 2.0, DESTINATION_SIZE), color)


func _node_position(node_id: int) -> Vector2:
	return MapPaths.node_position(World.city_graph, World.city_layout, node_id)
