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


## Comando: borrar la partida y sus respaldos para empezar de cero ("Empezar de nuevo" en
## Ajustes). Apaga el guardado automático para que el juego no vuelva a escribirla al cerrarse.
## false si algún archivo no se pudo borrar.
func erase_all() -> bool:
	set_autosave(false)
	var ok: bool = true
	for slot: String in [MAIN_SLOT, TEMP_SLOT] + BACKUP_SLOTS:
		ok = storage.remove_slot(slot) and ok
	return ok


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
	shot.fleet_cars = GameState.fleet_cars
	shot.has_hired_before = GameState.has_hired_before
	shot.wear = GameState.wear
	shot.broken = GameState.broken
	shot.car_id = GameState.car_id
	shot.car_owned = GameState.car_owned
	shot.rent_debt = GameState.rent_debt
	shot.taxi_upgrades = GameState.taxi_upgrades.duplicate()
	shot.home_id = GameState.home_id
	shot.owned_homes = GameState.owned_homes.duplicate()
	shot.home_rent_debt = GameState.home_rent_debt
	shot.home_upgrades = GameState.home_upgrades.duplicate()
	shot.prologue_seen = GameState.prologue_seen
	shot.extra = _progression()
	# Un trabajo a medias se pierde: cada conductor vuelve a donde lo empezó.
	shot.drivers = Fleet.records()
	return shot


## Lleva cada dato a su gestor dueño.
func apply(shot: GameSnapshot) -> void:
	Driving.place_taxi(shot.taxi_node)
	Progress.restore(shot.level, shot.xp)
	Garage.restore(
		shot.car_id, shot.car_owned, shot.rent_debt, shot.wear, shot.broken, shot.taxi_upgrades
	)
	Economy.restore(shot.money, shot.fuel, shot.stranded, shot.last_free_tow_at)
	Trips.restore(shot.trip, shot.reputation)
	Fleet.restore(shot.fleet_cars, shot.has_hired_before, shot.drivers)
	Housing.restore(shot.home_id, shot.owned_homes, shot.home_rent_debt, shot.home_upgrades)
	_apply_progression(shot.extra)
	# Antes del nombre: al cargar el nombre, la pantalla decide si muestra el prólogo.
	Story.restore(shot.prologue_seen)
	Profile.restore_name(shot.player_name)


## Parte de la fase 2: rival, hora, premios, retos, pasajeros, capítulos,
## mejoras de la empresa y panadería.
func _progression() -> ProgressionSnapshot:
	var extra: ProgressionSnapshot = ProgressionSnapshot.new()
	extra.rival_elapsed_s = GameState.rival_score.elapsed_s
	extra.rival_player_trips = GameState.rival_score.player_trips
	extra.rival_trips = GameState.rival_score.rival_trips
	extra.rival_company_trips = GameState.rival_score.company_trips.duplicate()
	extra.game_time_s = GameState.game_time_s
	extra.daily_last_day = GameState.daily_streak.last_day
	extra.daily_streak = GameState.daily_streak.streak
	extra.gold_bars = GameState.gold_bars
	extra.challenges_day = GameState.challenges_day
	for challenge: Challenge in GameState.challenges:
		extra.challenges.append(challenge.to_dict())
	extra.passenger_progress = GameState.passenger_progress.duplicate()
	extra.trips_since_special = GameState.trips_since_special
	extra.chapter_index = GameState.chapter_index
	extra.chapter_beat = GameState.chapter_beat
	extra.chapter_trips = GameState.chapter_trips
	extra.company_upgrades = GameState.company_upgrades.duplicate()
	extra.hq_level = GameState.hq_level
	extra.hq_frozen = GameState.hq_frozen
	extra.late.collection_cars = GameState.collection_cars.duplicate()
	extra.late.collection_sets = GameState.collection_sets.duplicate()
	extra.late.collection_challenges = GameState.collection_challenges
	extra.bakery_state = GameState.bakery_state
	extra.bakery_loan_left = GameState.bakery_loan_left
	extra.bakery_pending_s = GameState.bakery_pending_s
	extra.zone_board = GameState.zone_board.to_dict()
	extra.zone_pending_s = GameState.zone_pending_s
	extra.shops = GameState.shops.duplicate(true)
	extra.shops_pending_s = GameState.shops_pending_s
	extra.rival_standings = GameState.rival_standings.duplicate()
	extra.hegemony_elapsed_s = GameState.hegemony_elapsed_s
	extra.city_won = GameState.city_won
	extra.rival_shops = GameState.rival_shops.duplicate()
	extra.rentals = GameState.rentals.duplicate()
	extra.rentals_elapsed_s = GameState.rentals_elapsed_s
	extra.late.rosa_last_visit_day = GameState.rosa_last_visit_day
	extra.late.rosa_bonus_left_s = GameState.rosa_bonus_left_s
	extra.late.rival_trick = GameState.rival_trick
	extra.late.closed_shops = GameState.closed_shops.duplicate()
	extra.late.service_stars = GameState.service_stars
	extra.late.service_count = GameState.service_count
	extra.late.influence = GameState.influence
	extra.late.cities_sold = GameState.cities_sold
	extra.late.cities_delegated = GameState.cities_delegated
	extra.late.delegated_income = GameState.delegated_income
	extra.late.prestige_bonuses = GameState.prestige_bonuses.duplicate()
	extra.late.gold_offline_hours = GameState.gold_offline_hours
	extra.late.owned_paints = GameState.owned_paints.duplicate()
	extra.late.taxi_paint = GameState.taxi_paint
	_capture_goals(extra.goals)
	extra.race.standing = PlayerStanding.from_dict(GameState.player_standing.to_dict())
	extra.race.yesterday = GameState.share_yesterday.duplicate()
	extra.shop_history = ShopHistory.from_dict(GameState.shop_history.to_dict())
	extra.race.founding = CompanyFounding.from_dict(GameState.founding.to_dict())
	return extra


func _apply_progression(extra: ProgressionSnapshot) -> void:
	Rivals.restore(
		extra.rival_elapsed_s,
		extra.rival_player_trips,
		extra.rival_trips,
		extra.rival_company_trips
	)
	Weather.restore(extra.game_time_s)
	Rewards.restore(extra.daily_last_day, extra.daily_streak, extra.gold_bars)
	Challenges.restore(extra.challenges_day, extra.challenges)
	Passengers.restore(extra.passenger_progress, extra.trips_since_special)
	Chapters.restore(extra.chapter_index, extra.chapter_beat, extra.chapter_trips)
	Headquarters.restore(extra.hq_level, extra.hq_frozen)
	Company.restore(extra.company_upgrades)
	Business.restore(extra.bakery_state, extra.bakery_loan_left, extra.bakery_pending_s)
	Zones.restore(extra.zone_board, extra.zone_pending_s)
	Shops.restore(extra.shops, extra.shops_pending_s)
	Hegemony.restore(extra.rival_standings, extra.hegemony_elapsed_s, extra.city_won)
	RivalShops.restore(extra.rival_shops)
	Rentals.restore(extra.rentals, extra.rentals_elapsed_s)
	Family.restore(extra.late.rosa_last_visit_day, extra.late.rosa_bonus_left_s)
	Tricks.restore(extra.late.rival_trick, extra.late.closed_shops)
	# Va al final: suma lo que la partida ya ganó (taxi, flotilla, duelos, ciudad).
	var late: LateSections = extra.late
	Ratings.restore(late.service_stars, late.service_count)
	Prestige.restore(late.influence, late.cities_sold, late.cities_delegated, late.delegated_income)
	InfluenceBonuses.restore(late.prestige_bonuses)
	GoldShop.restore(late.gold_offline_hours, late.owned_paints, late.taxi_paint)
	Collection.restore(late.collection_cars, late.collection_sets, late.collection_challenges)
	var goals: GoalSections = extra.goals
	SeasonPass.restore(goals.pass_season, goals.pass_points, goals.pass_claimed)
	Achievements.restore(goals.achievements_done, goals.achievement_stats)
	Profile.restore_avatar(goals.avatar_id)
	CityRace.restore(extra.race.standing, extra.race.yesterday)
	Founding.restore(extra.race.founding)
	Shops.restore_history(extra.shop_history)


## Pase, logros y avatar (sprint 22) para el guardado.
func _capture_goals(goals: GoalSections) -> void:
	goals.pass_season = GameState.pass_season
	goals.pass_points = GameState.pass_points
	goals.pass_claimed = GameState.pass_claimed.duplicate()
	goals.achievements_done = GameState.achievements_done.duplicate()
	goals.achievement_stats = GameState.achievement_stats.duplicate()
	goals.avatar_id = GameState.avatar_id


## El tanque más grande (agencia o taxi propio con todas las mejoras): el guardado no puede
## tener más gasolina que eso.
func _largest_tank() -> float:
	var largest: float = 0.0
	for spec: CarSpec in Garage.catalog().cars():
		largest = maxf(largest, spec.tank_liters)
	var tree: UpgradeTree = Workshop.tree()
	var best_own: CarSpec = tree.apply(Garage.own_base_spec(), tree.maxed_levels())
	return maxf(largest, best_own.tank_liters)


## Límites de cordura según la configuración y el mapa.
func limits() -> SaveLimits:
	var result: SaveLimits = SaveLimits.new(World.city_graph, _largest_tank())
	result.reputation_min = int(Config.get_float("reputation", "min"))
	result.reputation_max = int(Config.get_float("reputation", "max"))
	result.name_min_length = Profile.min_length()
	result.name_max_length = Profile.max_length()
	result.max_money_growth = Config.get_float("save", "max_money_growth")
	result.money_growth_floor = Config.get_float("save", "money_growth_floor")
	result.max_cars = Headquarters.highest_max_cars()
	result.upgrades = Workshop.tree()
	result.homes = Housing.catalog()
	result.home_upgrades = Housing.upgrade_tree()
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
