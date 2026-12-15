extends Node2D
## Vista del barrio: dibuja el mapa, pone el taxi en su intersección y prepara la cámara.

@onready var _taxi: TaxiView = %Taxi
@onready var _camera: CityCamera = %CityCamera


func _ready() -> void:
	_taxi.place_at_node(World.taxi_start_node)
	_camera.setup(World.city_layout.map_rect(), _taxi.position)
