extends Node2D
## Prueba de rendimiento (spike) para el Moto G22. Código desechable: no es parte del juego.
##
## Dibuja un barrio de 80 intersecciones, mueve carros por rutas de Dijkstra y agrega lluvia.
## El modo automático recorre varias cargas, mide cada una y guarda el resultado en
## user://rendimiento.txt y en pantalla.

const COLS: int = 8
const ROWS: int = 10
const SPACING: float = 80.0
const MARGIN: Vector2 = Vector2(80.0, 200.0)
const CAR_SPEED: float = 120.0
const PHASE_SECONDS: float = 15.0
const WARMUP_SECONDS: float = 3.0
const RAIN_AMOUNT: int = 400
## Cada fase: [carros, lluvia]. Lluvia: 0 nada, 1 CPUParticles2D, 2 GPUParticles2D.
const PHASES: Array[Vector2i] = [
	Vector2i(10, 0),
	Vector2i(25, 0),
	Vector2i(50, 0),
	Vector2i(50, 1),
	Vector2i(50, 2),
	Vector2i(100, 1),
]

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _positions: Array[Vector2] = []
var _neighbors: Array[Array] = []
var _weights: Dictionary = {}
var _cars: Array[Dictionary] = []
var _car_texture: Texture2D = preload("res://icon.svg")
var _rain_cpu: CPUParticles2D
var _rain_gpu: GPUParticles2D
var _dijkstra_calls: int = 0
var _dijkstra_usec: int = 0
var _phase_index: int = -1
var _phase_time: float = 0.0
var _phase_fps: Array[float] = []
var _results: Array[String] = []

@onready var _info: Label = %InfoLabel
@onready var _result_label: Label = %ResultLabel
@onready var _buttons: HFlowContainer = %Buttons


func _ready() -> void:
	_rng.seed = 2026
	_build_graph()
	_build_roads()
	_build_rain()
	_set_car_count(10)
	_set_rain(0)
	_build_buttons()


func _process(delta: float) -> void:
	for car: Dictionary in _cars:
		_move_car(car, delta)
	_update_info()
	_update_auto(delta)


## Arranca el modo automático: recorre PHASES y anota el FPS de cada una.
func start_auto() -> void:
	_results.clear()
	_result_label.text = "Midiendo... no toques la pantalla"
	_start_phase(0)


func _on_cars_pressed(count: int) -> void:
	_set_car_count(count)


func _on_rain_pressed(mode: int) -> void:
	_set_rain(mode)


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/main/main.tscn")


func _build_buttons() -> void:
	for count: int in [10, 25, 50, 100]:
		_add_button("%d carros" % count, _on_cars_pressed.bind(count))
	_add_button("Sin lluvia", _on_rain_pressed.bind(0))
	_add_button("Lluvia CPU", _on_rain_pressed.bind(1))
	_add_button("Lluvia GPU", _on_rain_pressed.bind(2))
	_add_button("Prueba automática", start_auto)
	_add_button("Volver", _on_back_pressed)


func _add_button(text: String, action: Callable) -> void:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(150.0, 64.0)
	button.pressed.connect(action)
	_buttons.add_child(button)


func _build_graph() -> void:
	for row: int in ROWS:
		for col: int in COLS:
			_positions.append(MARGIN + Vector2(col, row) * SPACING)
			_neighbors.append([])
	for row: int in ROWS:
		for col: int in COLS:
			var index: int = row * COLS + col
			if col + 1 < COLS:
				_connect(index, index + 1)
			if row + 1 < ROWS:
				_connect(index, index + COLS)


func _connect(a: int, b: int) -> void:
	var weight: float = SPACING * _rng.randf_range(1.0, 2.5)
	_neighbors[a].append(b)
	_neighbors[b].append(a)
	_weights[Vector2i(a, b)] = weight
	_weights[Vector2i(b, a)] = weight


func _build_roads() -> void:
	for a: int in _positions.size():
		for b: int in _neighbors[a]:
			if b > a:
				var road: Line2D = Line2D.new()
				road.points = PackedVector2Array([_positions[a], _positions[b]])
				road.width = 14.0
				road.default_color = Color(0.25, 0.27, 0.32)
				add_child(road)


func _build_rain() -> void:
	_rain_cpu = CPUParticles2D.new()
	_rain_cpu.amount = RAIN_AMOUNT
	_rain_cpu.lifetime = 1.2
	_rain_cpu.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_rain_cpu.emission_rect_extents = Vector2(400.0, 10.0)
	_rain_cpu.position = Vector2(360.0, 0.0)
	_rain_cpu.direction = Vector2(0.1, 1.0)
	_rain_cpu.initial_velocity_min = 900.0
	_rain_cpu.initial_velocity_max = 1100.0
	_rain_cpu.scale_amount_min = 2.0
	_rain_cpu.color = Color(0.7, 0.8, 1.0, 0.6)
	add_child(_rain_cpu)
	_rain_gpu = GPUParticles2D.new()
	_rain_gpu.amount = RAIN_AMOUNT
	_rain_gpu.lifetime = 1.2
	_rain_gpu.position = Vector2(360.0, 0.0)
	var material: ParticleProcessMaterial = ParticleProcessMaterial.new()
	material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	material.emission_box_extents = Vector3(400.0, 10.0, 0.0)
	material.direction = Vector3(0.1, 1.0, 0.0)
	material.initial_velocity_min = 900.0
	material.initial_velocity_max = 1100.0
	material.gravity = Vector3.ZERO
	material.scale_min = 2.0
	material.color = Color(0.7, 0.8, 1.0, 0.6)
	_rain_gpu.process_material = material
	add_child(_rain_gpu)


func _set_rain(mode: int) -> void:
	_rain_cpu.emitting = mode == 1
	_rain_cpu.visible = mode == 1
	_rain_gpu.emitting = mode == 2
	_rain_gpu.visible = mode == 2


func _set_car_count(count: int) -> void:
	while _cars.size() > count:
		var removed: Dictionary = _cars.pop_back()
		var sprite: Sprite2D = removed["sprite"]
		sprite.queue_free()
	while _cars.size() < count:
		var sprite: Sprite2D = Sprite2D.new()
		sprite.texture = _car_texture
		sprite.scale = Vector2(0.25, 0.25)
		add_child(sprite)
		var start: int = _rng.randi_range(0, _positions.size() - 1)
		sprite.position = _positions[start]
		var car: Dictionary = {"sprite": sprite, "node": start, "path": []}
		_new_route(car)
		_cars.append(car)


func _new_route(car: Dictionary) -> void:
	var start: int = car["node"]
	var goal: int = _rng.randi_range(0, _positions.size() - 1)
	var begin: int = Time.get_ticks_usec()
	car["path"] = _dijkstra(start, goal)
	_dijkstra_usec += Time.get_ticks_usec() - begin
	_dijkstra_calls += 1


func _move_car(car: Dictionary, delta: float) -> void:
	var path: Array = car["path"]
	if path.is_empty():
		_new_route(car)
		return
	var sprite: Sprite2D = car["sprite"]
	var next_node: int = path[0]
	var target: Vector2 = _positions[next_node]
	sprite.position = sprite.position.move_toward(target, CAR_SPEED * delta)
	if sprite.position.is_equal_approx(target):
		car["node"] = next_node
		path.pop_front()


## Dijkstra con heap binario; devuelve los nodos desde start (excluido) hasta goal.
func _dijkstra(start: int, goal: int) -> Array:
	var dist: PackedFloat32Array = PackedFloat32Array()
	dist.resize(_positions.size())
	dist.fill(INF)
	var previous: PackedInt32Array = PackedInt32Array()
	previous.resize(_positions.size())
	previous.fill(-1)
	dist[start] = 0.0
	var heap: Array[Vector2] = [Vector2(0.0, start)]
	while not heap.is_empty():
		var current: Vector2 = _heap_pop(heap)
		var node: int = int(current.y)
		if node == goal:
			break
		if current.x > dist[node]:
			continue
		for next_node: int in _neighbors[node]:
			var weight: float = _weights[Vector2i(node, next_node)]
			var candidate: float = dist[node] + weight
			if candidate < dist[next_node]:
				dist[next_node] = candidate
				previous[next_node] = node
				_heap_push(heap, Vector2(candidate, next_node))
	var path: Array = []
	var step: int = goal
	while step != -1 and step != start:
		path.push_front(step)
		step = previous[step]
	return path


func _heap_push(heap: Array[Vector2], item: Vector2) -> void:
	heap.append(item)
	var child: int = heap.size() - 1
	while child > 0:
		var parent: int = (child - 1) >> 1
		if heap[parent].x <= heap[child].x:
			break
		var swap: Vector2 = heap[parent]
		heap[parent] = heap[child]
		heap[child] = swap
		child = parent


func _heap_pop(heap: Array[Vector2]) -> Vector2:
	var root: Vector2 = heap[0]
	var last: Vector2 = heap.pop_back()
	if heap.is_empty():
		return root
	heap[0] = last
	var parent: int = 0
	while true:
		var left: int = parent * 2 + 1
		var right: int = left + 1
		var smallest: int = parent
		if left < heap.size() and heap[left].x < heap[smallest].x:
			smallest = left
		if right < heap.size() and heap[right].x < heap[smallest].x:
			smallest = right
		if smallest == parent:
			break
		var swap: Vector2 = heap[parent]
		heap[parent] = heap[smallest]
		heap[smallest] = swap
		parent = smallest
	return root


func _update_info() -> void:
	var avg_usec: float = 0.0
	if _dijkstra_calls > 0:
		avg_usec = float(_dijkstra_usec) / _dijkstra_calls
	_info.text = (
		"FPS: %d\nCarros: %d\nDijkstra: %.0f µs promedio\nDraw calls: %d\nMemoria: %.1f MB"
		% [
			Engine.get_frames_per_second(),
			_cars.size(),
			avg_usec,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		]
	)


func _start_phase(index: int) -> void:
	_phase_index = index
	_phase_time = 0.0
	_phase_fps.clear()
	_dijkstra_calls = 0
	_dijkstra_usec = 0
	var phase: Vector2i = PHASES[index]
	_set_car_count(phase.x)
	_set_rain(phase.y)


func _update_auto(delta: float) -> void:
	if _phase_index < 0:
		return
	_phase_time += delta
	if _phase_time > WARMUP_SECONDS:
		_phase_fps.append(1.0 / maxf(delta, 0.0001))
	if _phase_time < PHASE_SECONDS:
		return
	_results.append(_phase_summary())
	if _phase_index + 1 < PHASES.size():
		_start_phase(_phase_index + 1)
		return
	_phase_index = -1
	_finish_auto()


func _phase_summary() -> String:
	var sorted_fps: Array[float] = _phase_fps.duplicate()
	sorted_fps.sort()
	var average: float = 0.0
	for value: float in sorted_fps:
		average += value
	average /= maxf(sorted_fps.size(), 1.0)
	var low: float = (
		sorted_fps[floori(sorted_fps.size() * 0.05)] if not sorted_fps.is_empty() else 0.0
	)
	var rain_names: Array[String] = ["sin lluvia", "lluvia CPU", "lluvia GPU"]
	var phase: Vector2i = PHASES[_phase_index]
	var avg_usec: float = float(_dijkstra_usec) / maxf(_dijkstra_calls, 1.0)
	return (
		"%d carros, %s: %.0f FPS promedio, %.0f FPS peor 5%%, Dijkstra %.0f µs"
		% [phase.x, rain_names[phase.y], average, low, avg_usec]
	)


func _finish_auto() -> void:
	var header: String = (
		"%s | %s | Godot %s"
		% [
			OS.get_model_name(),
			Time.get_datetime_string_from_system(),
			Engine.get_version_info()["string"],
		]
	)
	var report: String = header + "\n" + "\n".join(_results)
	_result_label.text = report
	var file: FileAccess = FileAccess.open("user://rendimiento.txt", FileAccess.WRITE)
	if file != null:
		file.store_string(report + "\n")
	print(report)
