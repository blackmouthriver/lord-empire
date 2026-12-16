extends Node
## La lucha por la ciudad entre todas las empresas (HU-77, HU-78). Calcula qué parte de la
## ciudad tiene cada una (barrios y negocios), guarda la del día anterior para la tendencia y,
## al cerrar cada día, revisa si una empresa rival domina tanto que saca al jugador: entonces
## pierde la sede y sus barrios (lo personal se queda).
##
## Flujo: city_day_ended -> end_day() -> CityShare / PlayerStanding (core) -> EventBus.


func _ready() -> void:
	EventBus.city_day_ended.connect(end_day)
	start()


## Partida nueva: nadie en peligro y sin tendencia.
func start() -> void:
	GameState.player_standing = PlayerStanding.new()
	GameState.share_yesterday = PackedFloat32Array()


## Carga lo guardado (lo usa SaveGame); la tendencia se descarta si no calza con las empresas.
func restore(standing: PlayerStanding, yesterday: PackedFloat32Array) -> void:
	start()
	GameState.player_standing = standing if standing != null else PlayerStanding.new()
	if yesterday.size() == Rivals.company_count() + 1:
		GameState.share_yesterday = yesterday.duplicate()


## Parte de la ciudad (0 a 1) de cada empresa: índice 0 el jugador, k + 1 la rival k.
func shares() -> PackedFloat32Array:
	var board: ZoneBoard = Zones.board()
	var owners: PackedInt32Array = PackedInt32Array()
	for district: int in board.district_count:
		owners.append(board.owner(district))
	var shop_owners: PackedInt32Array = PackedInt32Array()
	for spec: ShopSpec in Shops.catalog.shops():
		var owner_value: int = _shop_owner(spec.id)
		if owner_value != ZoneBoard.Owner.NONE:
			shop_owners.append(owner_value)
	return CityShare.shares(
		owners,
		shop_owners,
		Shops.catalog.shops().size(),
		Rivals.company_count(),
		Config.get_float("city_race", "shop_weight")
	)


## Cuánto cambió la parte de la empresa index (0 = jugador) desde el día anterior.
func trend(index: int) -> float:
	var now: PackedFloat32Array = shares()
	var before: PackedFloat32Array = GameState.share_yesterday
	if index < 0 or index >= now.size() or index >= before.size():
		return 0.0
	return now[index] - before[index]


## true si el jugador ya pelea la ciudad: tiene empresa (sede) y los rivales están en la calle.
func in_race() -> bool:
	return Headquarters.is_open() and Rivals.is_active()


## Barra de peligro del jugador (0 a 1).
func player_danger() -> float:
	return CityShare.danger(GameState.player_standing.danger_days, _defeat_days())


## Días que le quedan al jugador antes de perder la ciudad si nada cambia.
func days_left() -> int:
	return GameState.player_standing.days_left(_defeat_days())


## Barra de peligro de la empresa rival index: días sin barrios sobre los días para quedar
## vencida.
func rival_danger(index: int) -> float:
	var standing: RivalStanding = Hegemony.standing(index)
	if standing == null or standing.is_out():
		return 1.0 if standing != null else 0.0
	return CityShare.danger(standing.days_without, int(Config.get_float("rival", "defeat_days")))


## Negocios de la empresa index (-1 = jugador).
func shop_count(index: int) -> int:
	var count: int = 0
	for spec: ShopSpec in Shops.catalog.shops():
		if _shop_owner(spec.id) == _owner_value(index):
			count += 1
	return count


## Carros de la empresa index (-1 = jugador: su taxi propio y la flotilla).
func car_count(index: int) -> int:
	if index < 0:
		return GameState.fleet_cars + (1 if GameState.car_owned else 0)
	return Rivals.taxi_count(index)


## Valor de la empresa index (-1 = jugador): carros, barrios y negocios.
func company_value(index: int) -> float:
	var shop_value: float = 0.0
	for spec: ShopSpec in Shops.catalog.shops():
		if _shop_owner(spec.id) == _owner_value(index):
			shop_value += spec.cost
	return CityShare.company_value(
		car_count(index),
		Zones.board().count_of(_owner_value(index)),
		shop_value,
		Config.get_float("city_race", "value_per_car"),
		Config.get_float("city_race", "value_per_district")
	)


## Resumen para la pantalla de victoria o derrota (HU-78).
func summary() -> Dictionary:
	var out: int = 0
	for index: int in Rivals.companies().size():
		if Hegemony.is_out(index):
			out += 1
	return {
		"districts": Zones.board().player_count(),
		"shops": shop_count(-1),
		"cars": car_count(-1),
		"value": company_value(-1),
		"rivals_out": out,
		"losses": GameState.player_standing.losses,
	}


## Cierra un día de la ciudad: revisa el peligro del jugador y guarda la parte de cada empresa.
func end_day() -> void:
	var now: PackedFloat32Array = shares()
	var top: int = CityShare.top_rival(now)
	var top_share: float = now[top + 1] if top >= 0 else 0.0
	var standing: PlayerStanding = GameState.player_standing
	var lost: bool = standing.end_day(
		in_race(), top_share, Config.get_float("city_race", "dominance_share"), _defeat_days()
	)
	if lost:
		_lose_city()
		now = shares()
	elif standing.in_danger():
		EventBus.player_in_danger.emit(days_left())
	GameState.share_yesterday = now
	EventBus.city_shares_changed.emit()


## El jugador pierde la ciudad: la sede vuelve a garaje y la ciudad empieza de nuevo (nadie
## tiene barrios). Su dinero, casa, familia, carros y negocios se quedan.
func _lose_city() -> void:
	var board: ZoneBoard = Zones.board()
	var before: PackedInt32Array = PackedInt32Array()
	for district: int in board.district_count:
		before.append(board.owner(district))
	Headquarters.restore(0, GameState.hq_frozen)
	EventBus.hq_upgraded.emit(GameState.hq_level)
	Zones.start()
	GameState.city_won = false
	for district: int in before.size():
		if before[district] != ZoneBoard.Owner.NONE:
			EventBus.zone_owner_changed.emit(district, ZoneBoard.Owner.NONE, before[district])
	EventBus.city_lost.emit()


func _shop_owner(shop_id: String) -> int:
	if Shops.level(shop_id) > 0:
		return ZoneBoard.Owner.PLAYER
	var rival: int = RivalShops.owner_of(shop_id)
	return ZoneBoard.rival_owner(rival) if rival >= 0 else ZoneBoard.Owner.NONE


func _owner_value(index: int) -> int:
	return ZoneBoard.Owner.PLAYER if index < 0 else ZoneBoard.rival_owner(index)


func _defeat_days() -> int:
	return int(Config.get_float("city_race", "defeat_days"))
