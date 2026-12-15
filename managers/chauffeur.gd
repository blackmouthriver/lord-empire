extends Node
## Conductor para el taxi del jugador (HU-54): al crecer, el jugador le da su taxi a un
## conductor contratado y se dedica a dirigir la empresa; puede volver a manejar cuando quiera.
## El conductor trabaja con las mismas reglas que la flotilla. Si al volver el jugador no hay
## carro libre, ese conductor espera en el garaje sin trabajar ni cobrar.
##
## Flujo: escena -> assign()/take_wheel() -> ChauffeurRules (core) -> EventBus.

var _rules: ChauffeurRules = null
## Si había conductor en el taxi del jugador en el último aviso (para avisar solo cambios).
var _active: bool = false


func _ready() -> void:
	_rules = ChauffeurRules.from_dict(Config.get_section("chauffeur"))
	assert(_rules != null, "[chauffeur] mal formado en config/balance.json")
	EventBus.fleet_car_bought.connect(func(_cars: int) -> void: _wake_resting())
	EventBus.driver_left.connect(_on_driver_left)
	EventBus.game_loaded.connect(func() -> void: _active = has_driver())


## Reglas de apertura.
func rules() -> ChauffeurRules:
	return _rules


## true si ya se abrió: etapa de carrera y conductores contratados suficientes.
func is_unlocked() -> bool:
	return _rules.is_unlocked(Progress.stage(), Fleet.driver_count())


## true si un conductor maneja el taxi del jugador.
func has_driver() -> bool:
	return driver_index() >= 0


## Índice del conductor que maneja el taxi del jugador; -1 si lo maneja el jugador.
func driver_index() -> int:
	for index: int in GameState.drivers.size():
		if GameState.drivers[index].seat == ChauffeurRules.Seat.OWN_TAXI:
			return index
	return -1


## Conductores que van en un carro de la flotilla.
func fleet_drivers() -> int:
	return _count(ChauffeurRules.Seat.FLEET)


## Conductores que esperan en el garaje sin carro.
func resting_drivers() -> int:
	return _count(ChauffeurRules.Seat.RESTING)


## true si ahora se le puede dar el taxi a un conductor: está abierto, el taxi es propio,
## está libre (sin viaje, quieto y con gasolina) y nadie más lo maneja.
func can_assign() -> bool:
	return (
		is_unlocked()
		and not has_driver()
		and GameState.car_owned
		and not Trips.has_active_trip()
		and not Driving.is_driving()
		and not GameState.stranded
		and _pick() >= 0
	)


## Comando: darle el taxi del jugador a un conductor. Va primero el que espera en el garaje;
## si no hay, el de más nivel de la flotilla (su carro queda libre para contratar a otro).
func assign() -> bool:
	if not can_assign():
		return false
	GameState.drivers[_pick()].seat = ChauffeurRules.Seat.OWN_TAXI
	_announce()
	return true


## Comando: el jugador vuelve a manejar. Su conductor pasa a un carro libre o espera.
func take_wheel() -> bool:
	var index: int = driver_index()
	if index < 0:
		return false
	GameState.drivers[index].seat = ChauffeurRules.seat_after_return(
		GameState.fleet_cars, fleet_drivers()
	)
	_announce()
	return true


## true si un conductor guardado en seat cabe ahora (lo usa Fleet al cargar).
func fits(seat: int) -> bool:
	match seat:
		ChauffeurRules.Seat.FLEET:
			return fleet_drivers() < GameState.fleet_cars
		ChauffeurRules.Seat.OWN_TAXI:
			return not has_driver()
		ChauffeurRules.Seat.RESTING:
			return true
	return false


## El que va al taxi del jugador: el primero que espera o el de más nivel; -1 si no hay.
func _pick() -> int:
	var best: int = -1
	for index: int in GameState.drivers.size():
		var driver: FleetDriver = GameState.drivers[index]
		if driver.seat == ChauffeurRules.Seat.RESTING:
			return index
		if driver.seat != ChauffeurRules.Seat.FLEET:
			continue
		if best < 0 or driver.profile.tier > GameState.drivers[best].profile.tier:
			best = index
	return best


## Con un carro libre (se compró uno o se fue un conductor), el que espera vuelve a trabajar.
func _wake_resting() -> void:
	for driver: FleetDriver in GameState.drivers:
		if driver.seat == ChauffeurRules.Seat.RESTING and fleet_drivers() < GameState.fleet_cars:
			driver.seat = ChauffeurRules.Seat.FLEET


func _on_driver_left(_fired: bool) -> void:
	_wake_resting()
	# Si se fue el conductor del taxi del jugador, el jugador vuelve al volante.
	_announce()


## Avisa solo si cambió quién maneja el taxi del jugador.
func _announce() -> void:
	if has_driver() != _active:
		_active = has_driver()
		EventBus.chauffeur_changed.emit(_active)


func _count(seat: ChauffeurRules.Seat) -> int:
	var total: int = 0
	for driver: FleetDriver in GameState.drivers:
		if driver.seat == seat:
			total += 1
	return total
