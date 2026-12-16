class_name TaxiView
extends Node2D
## Taxi del jugador. Sigue al gestor Driving por el EventBus. Se dibuja con StreetArt: la
## forma depende del carro (agencia o propio) y el color de la pintura elegida (HU-64, HU-75).


func _ready() -> void:
	EventBus.taxi_moved.connect(_on_taxi_moved)
	position = Driving.taxi_position()
	# Pintura comprada con lingotes (HU-64).
	EventBus.paint_changed.connect(func(_id: String) -> void: queue_redraw())
	EventBus.car_rented.connect(func(_car_id: String) -> void: queue_redraw())
	EventBus.own_taxi_bought.connect(queue_redraw)


func _on_taxi_moved(world_position: Vector2, heading: Vector2) -> void:
	position = world_position
	if heading != Vector2.ZERO:
		# El dibujo mira hacia arriba; se gira para mirar hacia donde avanza.
		rotation = heading.angle() + PI / 2.0


func _draw() -> void:
	StreetArt.draw_car(self, GoldShop.paint_color(), StreetArt.shape_for(GameState.car_id))
