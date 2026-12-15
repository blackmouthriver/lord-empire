class_name DriverTaxiView
extends Node2D
## Taxi del conductor contratado: se dibuja igual que el del jugador pero de otro color, y
## sigue la posición que calcula el gestor Fleet. Arte de relleno.

const BODY_COLOR: Color = Color(0.2, 0.75, 0.95)
## Distancia mínima para cambiar hacia dónde mira (evita temblores cuando está quieto).
const MIN_TURN_DISTANCE: float = 0.5


func _ready() -> void:
	visible = Fleet.has_driver()
	position = Fleet.driver_position()
	EventBus.driver_hired.connect(func(_first_time: bool) -> void: _sync())
	EventBus.driver_left.connect(func(_fired: bool) -> void: _sync())


func _process(_delta: float) -> void:
	if not visible:
		return
	var target: Vector2 = Fleet.driver_position()
	var step: Vector2 = target - position
	if step.length() > MIN_TURN_DISTANCE:
		# El dibujo mira hacia arriba; se gira para mirar hacia donde avanza.
		rotation = step.angle() + PI / 2.0
	position = target


func _sync() -> void:
	visible = Fleet.has_driver()
	position = Fleet.driver_position()


func _draw() -> void:
	var body: Vector2 = TaxiView.BODY_SIZE
	var front: Vector2 = TaxiView.FRONT_SIZE
	draw_rect(Rect2(-body / 2.0, body), BODY_COLOR)
	draw_rect(Rect2(Vector2(-front.x / 2.0, -body.y / 2.0), front), TaxiView.FRONT_COLOR)
	draw_rect(Rect2(-TaxiView.ROOF_SIZE / 2.0, TaxiView.ROOF_SIZE), TaxiView.ROOF_COLOR)
	draw_rect(Rect2(-TaxiView.SIGN_SIZE / 2.0, TaxiView.SIGN_SIZE), TaxiView.SIGN_COLOR)
