extends Node
## Noticias de la ciudad (HU-60): cada hora de juego puede pasar algo por un rato. Tráfico o
## cierre de una calle (las rutas la evitan), una marcha u operativo en un barrio (salen menos
## pedidos ahí) o un movimiento de la bolsa (solo noticia hasta que se abra). No se guardan: al
## volver a la partida la ciudad está tranquila.
##
## Flujo: game_hour_changed / sim_ticked -> CityNews -> CityEvent (core) -> Weather (calles),
## OrderBoard (pedidos) y News (titulares).

var _events: Array[CityEvent] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	EventBus.game_hour_changed.connect(func(_hour: float) -> void: try_start())
	EventBus.sim_ticked.connect(advance)
	EventBus.order_spawned.connect(_on_order_spawned)


## Ciudad tranquila: termina todas las noticias en curso.
func start() -> void:
	var had_streets: bool = _touches_streets()
	_events.clear()
	if had_streets:
		Weather.refresh_streets()


## Cambia el azar (las pruebas pasan uno con semilla).
func set_rng(rng: RandomNumberGenerator) -> void:
	_rng = rng


## Noticias en curso.
func active() -> Array[CityEvent]:
	return _events


## Si toca (probabilidad por hora y tope de noticias), empieza una noticia. La devuelve o null.
func try_start(force: bool = false) -> CityEvent:
	var settings: Dictionary = Config.get_section("city_news")
	if _events.size() >= int(settings.get("max_active", 1)):
		return null
	if not force and _rng.randf_range(0.0, 1.0) >= float(settings.get("chance_per_hour", 0.0)):
		return null
	var stocks: Array = settings.get("stocks", [])
	var event: CityEvent = CityEvent.pick(
		settings, World.city_graph.street_count(), World.district_map.size(), stocks.size(), _rng
	)
	if event != null:
		_begin(event)
	return event


## Avanza seconds de juego: termina las noticias que ya pasaron.
func advance(seconds: float) -> void:
	for event: CityEvent in _events.duplicate():
		if event.advance(seconds):
			_events.erase(event)
			_end(event)


## Factor del peso de la calle street por las noticias de tráfico (lo usa Weather).
func street_factor(street: Street) -> float:
	if not _touches_streets():
		return 1.0
	var index: int = World.city_graph.streets().find(street)
	var factor: float = 1.0
	for event: CityEvent in _events:
		factor *= event.street_factor(index, Config.get_section("city_news"))
	return factor


## true si hay una marcha u operativo en el barrio district.
func is_protest(district: int) -> bool:
	for event: CityEvent in _events:
		if event.kind == CityEvent.Kind.PROTEST and event.target == district:
			return true
	return false


func _begin(event: CityEvent) -> void:
	_events.append(event)
	match event.kind:
		CityEvent.Kind.TRAFFIC, CityEvent.Kind.CLOSURE:
			Weather.refresh_streets()
		CityEvent.Kind.PROTEST:
			_clear_protest_orders(event.target)
	News.push(_headline(event, false))
	EventBus.city_event_started.emit(event)


func _end(event: CityEvent) -> void:
	if event.kind == CityEvent.Kind.TRAFFIC or event.kind == CityEvent.Kind.CLOSURE:
		Weather.refresh_streets()
	if event.kind != CityEvent.Kind.STOCK:
		News.push(_headline(event, true))


func _headline(event: CityEvent, ended: bool) -> Headline:
	var kind: String = CityEvent.Kind.keys()[event.kind]
	if event.kind == CityEvent.Kind.STOCK:
		var stocks: Array = Config.get_section("city_news").get("stocks", [])
		var key: String = "NEWS_STOCK_UP" if event.change_pct > 0 else "NEWS_STOCK_DOWN"
		return Headline.new(key, [tr(str(stocks[event.target])), absi(event.change_pct)])
	var place: String = _place(event)
	return Headline.new("NEWS_%s_%s" % [kind, "END" if ended else "START"], [place])


## Barrio de la noticia: el de la marcha o el de la calle con tráfico.
func _place(event: CityEvent) -> String:
	var district: District = null
	if event.kind == CityEvent.Kind.PROTEST:
		district = World.district_map.district(event.target)
	else:
		var streets: Array[Street] = World.city_graph.streets()
		if event.target < streets.size():
			district = World.district_of_node(streets[event.target].from_id)
	return tr("NEWS_PLACE_CITY") if district == null else tr(district.name_key)


## Al empezar una marcha se van los pedidos libres de ese barrio.
func _clear_protest_orders(district: int) -> void:
	var board: OrderBoard = GameState.order_board
	if board == null:
		return
	for order: Order in board.visible_orders():
		if _district_index(order.origin) == district and board.claimants(order.id).is_empty():
			board.remove(order.id)
			EventBus.order_expired.emit(order)


## Durante una marcha, la mayoría de los pedidos nuevos de ese barrio no salen.
func _on_order_spawned(order: Order) -> void:
	if not is_protest(_district_index(order.origin)):
		return
	if _rng.randf_range(0.0, 1.0) < Config.get_float("city_news", "protest_drop_chance"):
		_drop_order.call_deferred(order)


func _drop_order(order: Order) -> void:
	var board: OrderBoard = GameState.order_board
	if board != null and board.claimants(order.id).is_empty() and board.remove(order.id):
		EventBus.order_expired.emit(order)


func _district_index(node_id: int) -> int:
	if World.district_map == null or not World.city_graph.has_node(node_id):
		return -1
	return World.district_map.index_at(World.city_graph.node_grid_position(node_id))


func _touches_streets() -> bool:
	for event: CityEvent in _events:
		if event.kind == CityEvent.Kind.TRAFFIC or event.kind == CityEvent.Kind.CLOSURE:
			return true
	return false
