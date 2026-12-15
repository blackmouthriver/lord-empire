extends Node
## Gestor del guardado: guarda la partida cada [save.autosave_s] segundos, al ir a segundo plano
## y al salir, y la carga al abrir el juego (ADR 0003).
##
## Cada guardado se escribe primero en un archivo temporal y luego se renombra; los dos
## guardados anteriores quedan como respaldo. Al cargar se usa el más nuevo que tenga firma
## válida y valores creíbles.

## Resultado de cargar: partida nueva, cargada, cargada desde un respaldo o todo dañado.
enum LoadOutcome { NEW_GAME, LOADED, LOADED_BACKUP, ALL_DAMAGED }

const MAIN_SLOT: String = "save.json"
const BACKUP_SLOTS: Array[String] = ["save.bak1.json", "save.bak2.json"]
const TEMP_SLOT: String = "save.tmp"
## Sal de la firma. No es un secreto: la firma solo frena ediciones casuales (ADR 0003).
const SIGNATURE_SALT: String = "lord-empire-taxi-tycoon-save-format"

var storage: SaveStorage = FileSaveStorage.new()
var last_outcome: LoadOutcome = LoadOutcome.NEW_GAME
var _autosave_enabled: bool = false
var _loaded: bool = false
var _since_save: float = 0.0
var _migrator: SaveMigrator = SaveMigrator.new(SaveMigrations.steps())


func _process(delta: float) -> void:
	if not _autosave_enabled:
		return
	_since_save += delta
	if _since_save >= Config.get_float("save", "autosave_s"):
		save_game()


func _notification(what: int) -> void:
	var leaving: bool = (
		what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST
	)
	if leaving and _autosave_enabled:
		save_game()


## Cambia dónde se guarda (las pruebas usan MemorySaveStorage).
func set_storage(new_storage: SaveStorage) -> void:
	storage = new_storage


## Activa o pausa el guardado automático.
func set_autosave(enabled: bool) -> void:
	_autosave_enabled = enabled
	_since_save = 0.0


## true si el guardado automático está activo.
func is_autosave_enabled() -> bool:
	return _autosave_enabled


## Comando: guardar ya. false si no se pudo escribir.
func save_game() -> bool:
	_since_save = 0.0
	var now: float = Services.clock.now_unix()
	var text: String = SaveCodec.encode(snapshot().to_dict(now), _key())
	if not storage.write_text(TEMP_SLOT, text):
		push_warning("No se pudo escribir el guardado temporal.")
		return false
	if storage.has_slot(BACKUP_SLOTS[0]):
		storage.rename_slot(BACKUP_SLOTS[0], BACKUP_SLOTS[1])
	if storage.has_slot(MAIN_SLOT):
		storage.rename_slot(MAIN_SLOT, BACKUP_SLOTS[0])
	return storage.rename_slot(TEMP_SLOT, MAIN_SLOT)


## Carga la partida más nueva que sirva, la aplica y paga las ganancias offline desde que se
## guardó. Con ALL_DAMAGED no cambia nada: la escena ofrece empezar de nuevo.
func load_game() -> LoadOutcome:
	var slots: Array[String] = [MAIN_SLOT]
	slots.append_array(BACKUP_SLOTS)
	var found: Array[GameSnapshot] = []
	var any_file: bool = false
	for slot: String in slots:
		any_file = any_file or storage.has_slot(slot)
		found.append(_read_slot(slot))
	last_outcome = _pick_and_apply(found, any_file)
	_loaded = true
	return last_outcome


## true si ya se intentó cargar la partida en esta ejecución del juego.
func has_loaded() -> bool:
	return _loaded


## Foto del estado actual de la partida.
func snapshot() -> GameSnapshot:
	var shot: GameSnapshot = GameSnapshot.new()
	shot.money = GameState.money
	shot.player_name = GameState.player_name
	shot.level = GameState.level
	shot.xp = GameState.xp
	shot.taxi_node = Driving.current_node()
	shot.reputation = GameState.reputation
	shot.fuel = GameState.fuel
	shot.stranded = GameState.stranded
	shot.last_free_tow_at = GameState.last_free_tow_at
	shot.trip = GameState.active_trip
	shot.has_second_car = GameState.has_second_car
	shot.has_hired_before = GameState.has_hired_before
	shot.wear = GameState.wear
	shot.broken = GameState.broken
	shot.car_id = GameState.car_id
	shot.car_owned = GameState.car_owned
	shot.rent_debt = GameState.rent_debt
	var contract: DriverContract = GameState.driver_contract
	shot.driver_hired = contract != null
	if contract != null:
		# Un trabajo a medias se pierde: el conductor vuelve a donde lo empezó.
		shot.driver_node = GameState.driver_agent.node
		shot.driver_debt = contract.debt
		shot.driver_unpaid_s = contract.unpaid_s
		shot.driver_warned = contract.warned
	return shot


## Lleva cada dato a su gestor dueño.
func apply(shot: GameSnapshot) -> void:
	Driving.place_taxi(shot.taxi_node)
	Progress.restore(shot.level, shot.xp)
	Garage.restore(shot.car_id, shot.car_owned, shot.rent_debt, shot.wear, shot.broken)
	Economy.restore(shot.money, shot.fuel, shot.stranded, shot.last_free_tow_at)
	Trips.restore(shot.trip, shot.reputation)
	Fleet.restore(shot.has_second_car, shot.has_hired_before, _contract_of(shot), shot.driver_node)
	Profile.restore_name(shot.player_name)


func _contract_of(shot: GameSnapshot) -> DriverContract:
	if not shot.driver_hired:
		return null
	var grace_s: float = Config.get_float("driver", "grace_hours") * Fleet.HOUR_S
	var contract: DriverContract = DriverContract.new(Fleet.salary_per_hour(), grace_s)
	contract.debt = shot.driver_debt
	contract.unpaid_s = shot.driver_unpaid_s
	contract.warned = shot.driver_warned
	return contract


## El tanque más grande de la agencia: el guardado no puede tener más gasolina que eso.
func _largest_tank() -> float:
	var largest: float = 0.0
	for spec: CarSpec in Garage.catalog().cars():
		largest = maxf(largest, spec.tank_liters)
	return largest


## Límites de cordura según la configuración y el mapa.
func limits() -> SaveLimits:
	var result: SaveLimits = SaveLimits.new(World.city_graph, _largest_tank())
	result.reputation_min = int(Config.get_float("reputation", "min"))
	result.reputation_max = int(Config.get_float("reputation", "max"))
	result.name_min_length = Profile.min_length()
	result.name_max_length = Profile.max_length()
	result.max_money_growth = Config.get_float("save", "max_money_growth")
	result.money_growth_floor = Config.get_float("save", "money_growth_floor")
	return result


func _pick_and_apply(found: Array[GameSnapshot], any_file: bool) -> LoadOutcome:
	if not any_file:
		return LoadOutcome.NEW_GAME
	var rules: SaveLimits = limits()
	for i: int in found.size():
		var candidate: GameSnapshot = found[i]
		if candidate == null:
			continue
		var previous: GameSnapshot = _first_valid_after(found, i)
		if not SaveSanity.is_plausible(candidate, rules, previous):
			push_warning("Guardado %d descartado: valores no creíbles." % i)
			continue
		apply(candidate)
		Offline.catch_up(candidate.saved_at, Services.clock.now_unix())
		return LoadOutcome.LOADED if i == 0 else LoadOutcome.LOADED_BACKUP
	return LoadOutcome.ALL_DAMAGED


func _first_valid_after(found: Array[GameSnapshot], index: int) -> GameSnapshot:
	for i: int in range(index + 1, found.size()):
		if found[i] != null:
			return found[i]
	return null


## Lee una ranura; null si no existe o no sirve (dañada, firma inválida o versión rara).
func _read_slot(slot: String) -> GameSnapshot:
	if not storage.has_slot(slot):
		return null
	var read: SaveReadResult = SaveCodec.decode(storage.read_text(slot), _key())
	if not read.is_ok():
		push_warning(
			"Guardado %s descartado (%s)." % [slot, SaveReadResult.Status.keys()[read.status]]
		)
		return null
	var payload: Dictionary = _migrator.migrate(read.payload, GameSnapshot.VERSION)
	if payload.is_empty():
		return null
	return GameSnapshot.from_dict(payload, Services.clock.now_unix())


func _key() -> PackedByteArray:
	return SIGNATURE_SALT.to_utf8_buffer()
