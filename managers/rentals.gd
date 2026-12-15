extends Node
## Propiedades para arrendar (HU-40): comprarlas, cobrar el arriendo cada día de juego, pagar
## servicios (solos con administrador), decidir en los eventos de inquilinos y vender con
## plusvalía si el barrio es del jugador.
##
## Flujo: sim_ticked -> advance() -> RentalProperty (core) -> EventBus; escena -> buy(),
## set_admin(), pay_services(), decide(), sell().

var _specs: Array[RentalSpec] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_specs = RentalSpec.list_from(_settings().get("list"))
	assert(not _specs.is_empty(), "[properties.list] mal formado en config/balance.json")
	_rng.randomize()
	EventBus.sim_ticked.connect(advance)
	start()


## Partida nueva: ninguna propiedad.
func start() -> void:
	GameState.rentals.clear()
	GameState.rentals_elapsed_s = 0.0


## Carga lo guardado (lo usa SaveGame); se descartan propiedades que no existen.
func restore(saved: Dictionary[String, RentalProperty], elapsed_s: float) -> void:
	start()
	for id: String in saved:
		if spec(id) != null:
			GameState.rentals[id] = saved[id]
	GameState.rentals_elapsed_s = clampf(elapsed_s, 0.0, Housing.day_seconds())


## Cambia el azar de los eventos (las pruebas pasan uno con semilla).
func set_rng(rng: RandomNumberGenerator) -> void:
	_rng = rng


## Propiedades del mapa.
func specs() -> Array[RentalSpec]:
	return _specs


## Propiedad id; null si no existe.
func spec(id: String) -> RentalSpec:
	for candidate: RentalSpec in _specs:
		if candidate.id == id:
			return candidate
	return null


## La propiedad comprada id; null si no es del jugador.
func owned(id: String) -> RentalProperty:
	return GameState.rentals.get(id)


## true si se puede comprar: existe, no es suya y alcanza el dinero.
func can_buy(id: String) -> bool:
	var found: RentalSpec = spec(id)
	return found != null and owned(id) == null and GameState.money.to_float() >= found.cost


## Comando: comprar la propiedad id para arrendarla.
func buy(id: String) -> bool:
	if not can_buy(id) or not GameState.try_spend(BigNumber.from_float(spec(id).cost)):
		return false
	GameState.rentals[id] = RentalProperty.new(spec(id).cost)
	EventBus.rental_changed.emit(id)
	return true


## Comando: contratar o despedir al administrador (paga los servicios solo, cobra una parte).
func set_admin(id: String, on: bool) -> bool:
	var property: RentalProperty = owned(id)
	if property == null:
		return false
	property.admin = on
	EventBus.rental_changed.emit(id)
	return true


## Comando: pagar los servicios pendientes. false si no alcanza o no hay nada que pagar.
func pay_services(id: String) -> bool:
	var property: RentalProperty = owned(id)
	if property == null or property.unpaid_services <= 0.0:
		return false
	if not GameState.try_spend(BigNumber.from_float(property.unpaid_services)):
		return false
	property.pay_services()
	EventBus.rental_changed.emit(id)
	return true


## Comando: decidir en el evento de inquilino pendiente. false si no corresponde o no alcanza.
func decide(id: String, choice: RentalProperty.Choice) -> bool:
	var property: RentalProperty = owned(id)
	if property == null or not property.fits(choice):
		return false
	var cost: float = property.choice_cost(choice, _settings())
	if cost > 0.0 and not GameState.try_spend(BigNumber.from_float(cost)):
		return false
	property.decide(choice, _settings(), _rng)
	EventBus.rental_changed.emit(id)
	return true


## Lo que pagan hoy por la propiedad si se vende (más si el barrio es del jugador).
func sale_price(id: String) -> float:
	var property: RentalProperty = owned(id)
	if property == null:
		return 0.0
	return property.sale_price(_dominated(id), _settings())


## Comando: vender la propiedad.
func sell(id: String) -> bool:
	if owned(id) == null:
		return false
	GameState.add_money(BigNumber.from_float(sale_price(id)))
	GameState.rentals.erase(id)
	EventBus.rental_changed.emit(id)
	return true


## Avanza seconds de juego; al cerrar cada día cobra arriendos y servicios.
func advance(seconds: float) -> void:
	if GameState.rentals.is_empty():
		return
	GameState.rentals_elapsed_s += maxf(seconds, 0.0)
	while GameState.rentals_elapsed_s >= Housing.day_seconds():
		GameState.rentals_elapsed_s -= Housing.day_seconds()
		_end_day()


func _end_day() -> void:
	var income: float = 0.0
	for id: String in GameState.rentals:
		var property: RentalProperty = GameState.rentals[id]
		var info: RentalSpec = spec(id)
		var had_event: bool = property.event != RentalProperty.Event.NONE
		income += property.end_day(info.rent_per_day, info.services_per_day, _settings(), _rng)
		if property.admin:
			income -= RentalProperty.admin_cost(
				info.rent_per_day, info.services_per_day, _settings()
			)
		if not had_event and property.event != RentalProperty.Event.NONE:
			EventBus.rental_event.emit(id, property.event)
	if income >= 0.0:
		GameState.add_money(BigNumber.from_float(income))
	else:
		GameState.try_spend(BigNumber.from_float(minf(-income, GameState.money.to_float())))
	EventBus.rentals_paid.emit(income)


func _dominated(id: String) -> bool:
	var info: RentalSpec = spec(id)
	var cell: Vector2i = World.city_graph.node_grid_position(info.node)
	return Zones.board().owner(World.district_map.index_at(cell)) == ZoneBoard.Owner.PLAYER


func _settings() -> Dictionary:
	return Config.get_section("properties")
