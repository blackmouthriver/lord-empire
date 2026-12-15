class_name TrafficLayer
extends Node2D
## Marca en rojo las avenidas llenas en hora pico (HU-24), para que el jugador entienda por qué
## la ruta las esquiva. Solo dibuja: escucha weather_changed.

const JAM_COLOR: Color = Color(0.9, 0.15, 0.1, 0.35)

var _rush: bool = false


func _ready() -> void:
	EventBus.weather_changed.connect(_on_weather_changed)
	var state: WeatherState = Weather.state()
	_rush = state != null and state.rush


func _on_weather_changed(_raining: bool, rush: bool) -> void:
	_rush = rush
	queue_redraw()


func _draw() -> void:
	var rules: WeatherRules = Weather.rules()
	if not _rush or rules == null:
		return
	var graph: CityGraph = World.city_graph
	var layout: CityLayout = World.city_layout
	for street: Street in graph.streets():
		var from_cell: Vector2i = graph.node_grid_position(street.from_id)
		var to_cell: Vector2i = graph.node_grid_position(street.to_id)
		if rules.is_avenue_street(from_cell, to_cell):
			draw_line(
				layout.grid_to_world(from_cell),
				layout.grid_to_world(to_cell),
				JAM_COLOR,
				layout.street_width
			)
