extends Node
## Hegemonía de la ciudad (HU-56): al cerrar cada día de juego revisa qué empresas rivales
## siguen sin barrios; con [rival.defeat_days] días seguidos quedan vencidas y dejan la calle.
## A una vencida (si vende) se le compra la empresa: sus taxis pasan a la flotilla y sus
## barrios al jugador. Dominar todos los barrios gana la ciudad.
##
## Flujo: sim_ticked -> advance() -> RivalStanding (core) -> EventBus; escena -> buy().


func _ready() -> void:
	EventBus.sim_ticked.connect(advance)
	EventBus.zone_owner_changed.connect(
		func(_district: int, _owner: int, _previous: int) -> void: _check_city()
	)
	start()


## Partida nueva: todas las empresas compiten y la ciudad está por ganar.
func start() -> void:
	GameState.rival_standings.clear()
	for index: int in Rivals.company_count():
		GameState.rival_standings.append(RivalStanding.new())
	GameState.hegemony_elapsed_s = 0.0
	GameState.city_won = false


## Carga lo guardado (lo usa SaveGame); si no calza con las empresas, empieza de cero.
func restore(standings: Array[RivalStanding], elapsed_s: float, won: bool) -> void:
	start()
	if standings.size() == GameState.rival_standings.size():
		GameState.rival_standings = standings.duplicate()
	GameState.hegemony_elapsed_s = clampf(elapsed_s, 0.0, Housing.day_seconds())
	GameState.city_won = won


## Cómo va la empresa rival index; null si no existe.
func standing(index: int) -> RivalStanding:
	var all: Array[RivalStanding] = GameState.rival_standings
	return all[index] if index >= 0 and index < all.size() else null


## true si la empresa rival index ya no compite (vencida o comprada): no saca taxis.
func is_out(index: int) -> bool:
	var now: RivalStanding = standing(index)
	return now != null and now.is_out()


## Precio de comprar la empresa rival index ahora (sube con sus taxis).
func buy_cost(index: int) -> BigNumber:
	var rival: RivalCompany = Rivals.company(index)
	var taxis: int = 0 if rival == null else rival.taxis_for_stage(Progress.stage())
	return RivalStanding.buy_cost(
		Config.get_float("rival", "buy_base_cost"),
		Config.get_float("rival", "buy_cost_per_taxi"),
		taxis
	)


## true si se puede comprar la empresa index: está vencida, vende, no se compró y alcanza.
func can_buy(index: int) -> bool:
	var now: RivalStanding = standing(index)
	var rival: RivalCompany = Rivals.company(index)
	if now == null or rival == null or not rival.buyable or not now.defeated or now.bought:
		return false
	return GameState.money.is_greater_or_equal(buy_cost(index))


## Comando: comprar la empresa rival index. Sus taxis llegan a la flotilla como carros (hasta
## el cupo de la sede) y sus barrios pasan al jugador.
func buy(index: int) -> bool:
	if not can_buy(index) or not GameState.try_spend(buy_cost(index)):
		return false
	var cars: int = Rivals.company(index).taxis_for_stage(Progress.stage())
	cars = mini(cars, maxi(Fleet.max_cars() - GameState.fleet_cars, 0))
	standing(index).bought = true
	_take_districts(index)
	if cars > 0:
		GameState.fleet_cars += cars
		EventBus.fleet_car_bought.emit(GameState.fleet_cars)
	EventBus.rival_bought.emit(index, cars)
	return true


## Avanza seconds de juego; al cerrar cada día revisa a todas las empresas.
func advance(seconds: float) -> void:
	if not Rivals.is_active():
		return
	GameState.hegemony_elapsed_s += maxf(seconds, 0.0)
	var day_s: float = Housing.day_seconds()
	while GameState.hegemony_elapsed_s >= day_s:
		GameState.hegemony_elapsed_s -= day_s
		_end_day()
		EventBus.city_day_ended.emit()


func _end_day() -> void:
	var defeat_days: int = int(Config.get_float("rival", "defeat_days"))
	for index: int in GameState.rival_standings.size():
		var in_city: bool = Rivals.wanted_taxis(index) > 0
		var owns: bool = Zones.board().count_of(ZoneBoard.rival_owner(index)) > 0
		if GameState.rival_standings[index].end_day(in_city, owns, defeat_days):
			EventBus.rival_defeated.emit(index)


func _take_districts(index: int) -> void:
	var board: ZoneBoard = Zones.board()
	var before: PackedInt32Array = PackedInt32Array()
	for district: int in board.district_count:
		before.append(board.owner(district))
	board.transfer_rival(index)
	for district: int in board.district_count:
		if board.owner(district) != before[district]:
			EventBus.zone_owner_changed.emit(district, board.owner(district), before[district])


## Todos los barrios del jugador: gana la ciudad (una vez).
func _check_city() -> void:
	var board: ZoneBoard = Zones.board()
	if GameState.city_won or board == null or board.district_count == 0:
		return
	if board.player_count() == board.district_count:
		GameState.city_won = true
		EventBus.city_won.emit()
