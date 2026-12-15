extends Node
## Trampas de Salgado (HU-42): al cerrar cada día de juego puede llegar el rumor de una trampa
## (reseñas falsas, robo de un conductor o denuncia a un negocio). El jugador tiene unos días
## para comprar la defensa (publicidad, bono de lealtad o abogado); si no, la trampa cae.
##
## Flujo: EventBus.city_day_ended -> end_day() -> RivalTrick (core) -> EventBus; la escena
## manda defend().

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	EventBus.city_day_ended.connect(end_day)
	start()


## Partida nueva: sin trampas ni negocios cerrados.
func start() -> void:
	GameState.rival_trick = null
	GameState.closed_shops = {}


## Carga lo guardado (lo usa SaveGame). Negocios que no existen o días raros se descartan.
func restore(trick: RivalTrick, closed: Dictionary) -> void:
	start()
	GameState.rival_trick = trick
	var max_days: int = int(_setting("lawsuit_days"))
	for key: Variant in closed:
		var days: int = clampi(int(closed[key]), 0, max_days)
		if Shops.catalog != null and Shops.catalog.find(str(key)) != null and days > 0:
			GameState.closed_shops[str(key)] = days


## Cambia el azar (las pruebas pasan uno con semilla).
func set_rng(rng: RandomNumberGenerator) -> void:
	_rng = rng


## La trampa que viene, o null si no hay.
func pending() -> RivalTrick:
	return GameState.rival_trick


## true si el negocio shop_id está cerrado por una denuncia.
func is_closed(shop_id: String) -> bool:
	return GameState.closed_shops.get(shop_id, 0) > 0


## Lo que cuesta defenderse de la trampa que viene; 0 si no hay.
func defense_cost() -> float:
	var trick: RivalTrick = pending()
	if trick == null:
		return 0.0
	return RivalTrick.defense_cost(
		trick.kind, Config.get_section("tricks"), Fleet.salary_per_hour(), Fleet.driver_count()
	)


## true si hay una trampa sin defender y alcanza el dinero.
func can_defend() -> bool:
	var trick: RivalTrick = pending()
	return trick != null and not trick.defended and GameState.money.to_float() >= defense_cost()


## Comando: comprar la defensa contra la trampa que viene.
func defend() -> bool:
	if not can_defend():
		return false
	if not GameState.try_spend(BigNumber.from_float(defense_cost())):
		return false
	GameState.rival_trick.defended = true
	EventBus.trick_defended.emit(GameState.rival_trick.kind)
	return true


## Cierra un día de juego: reabre negocios, deja caer la trampa que toca o trae un rumor nuevo.
func end_day() -> void:
	_reopen_shops()
	var trick: RivalTrick = pending()
	if trick != null:
		if trick.end_day():
			_land(trick)
		return
	_maybe_start()


func _maybe_start() -> void:
	if Progress.stage() < int(_setting("min_stage")) or Hegemony.is_out(_salgado()):
		return
	var options: Array[RivalTrick.Kind] = [RivalTrick.Kind.FAKE_REVIEWS]
	if not _fleet_drivers().is_empty():
		options.append(RivalTrick.Kind.POACH_DRIVER)
	var open_shops: Array[String] = _open_shops()
	if not open_shops.is_empty():
		options.append(RivalTrick.Kind.LAWSUIT)
	var kind: RivalTrick.Kind = RivalTrick.pick(options, _setting("chance_per_day"), _rng)
	if kind == RivalTrick.Kind.NONE:
		return
	var target: String = ""
	if kind == RivalTrick.Kind.LAWSUIT:
		target = open_shops[_rng.randi_range(0, open_shops.size() - 1)]
	GameState.rival_trick = RivalTrick.new(kind, maxi(int(_setting("warning_days")), 1), target)
	EventBus.trick_rumor.emit(kind)


func _land(trick: RivalTrick) -> void:
	GameState.rival_trick = null
	if not trick.defended:
		match trick.kind:
			RivalTrick.Kind.FAKE_REVIEWS:
				var loss: int = RivalTrick.reputation_loss(
					GameState.reputation,
					int(_setting("fake_reviews_loss")),
					_setting("max_reputation_fraction")
				)
				Trips.change_reputation(-loss)
			RivalTrick.Kind.POACH_DRIVER:
				_poach_driver()
			RivalTrick.Kind.LAWSUIT:
				if Shops.level(trick.target) > 0:
					GameState.closed_shops[trick.target] = int(_setting("lawsuit_days"))
	EventBus.trick_landed.emit(trick.kind, trick.defended)


## Salgado se lleva a un conductor de la flotilla (nunca al chofer del jugador).
func _poach_driver() -> void:
	var candidates: Array[int] = _fleet_drivers()
	if candidates.is_empty():
		return
	GameState.drivers.remove_at(candidates[_rng.randi_range(0, candidates.size() - 1)])
	EventBus.driver_left.emit(false)


func _fleet_drivers() -> Array[int]:
	var result: Array[int] = []
	for index: int in GameState.drivers.size():
		if GameState.drivers[index].seat == ChauffeurRules.Seat.FLEET:
			result.append(index)
	return result


func _open_shops() -> Array[String]:
	var result: Array[String] = []
	for shop_id: String in GameState.shops:
		if Shops.level(shop_id) > 0 and not is_closed(shop_id):
			result.append(shop_id)
	return result


func _reopen_shops() -> void:
	for shop_id: String in GameState.closed_shops.keys():
		GameState.closed_shops[shop_id] -= 1
		if GameState.closed_shops[shop_id] <= 0:
			GameState.closed_shops.erase(shop_id)


func _salgado() -> int:
	for index: int in Rivals.companies().size():
		if Rivals.company(index).id == Rivals.COMPANY:
			return index
	return 0


func _setting(key: String) -> float:
	return Config.get_float("tricks", key)
