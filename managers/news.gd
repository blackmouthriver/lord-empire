extends Node
## Gestor del noticiero (HU-27): convierte lo que pasa en el juego en titulares para la cinta
## de abajo de la pantalla. Lluvia que viene, hora pico, el rival, logros del jugador y, si no
## hay noticias, titulares de relleno de la ciudad.
##
## Flujo: EventBus -> push() -> NewsFeed (core) -> next_text() <- escena NewsTicker.

var _feed: NewsFeed = null
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _rush: bool = false
var _leader: RivalScore.Leader = RivalScore.Leader.TIED


func _ready() -> void:
	_rng.randomize()
	start()
	EventBus.rain_warning.connect(func() -> void: push(Headline.new("NEWS_RAIN_SOON")))
	EventBus.weather_changed.connect(_on_weather_changed)
	EventBus.rival_score_changed.connect(_on_rival_score)
	EventBus.leveled_up.connect(_on_leveled_up)
	EventBus.own_taxi_bought.connect(func() -> void: push(Headline.new("NEWS_OWN_TAXI")))
	EventBus.fleet_car_bought.connect(
		func(cars: int) -> void: push(Headline.new("NEWS_FLEET_CAR", [cars]))
	)
	EventBus.driver_hired.connect(
		func(_first: bool) -> void: push(Headline.new("NEWS_DRIVER_HIRED"))
	)
	EventBus.home_bought.connect(func(_id: String) -> void: push(Headline.new("NEWS_HOME_BOUGHT")))
	EventBus.zone_owner_changed.connect(_on_zone_owner_changed)
	EventBus.order_taken.connect(_on_order_taken)
	EventBus.driver_promoted.connect(
		func(_driver_name: String, tier: int) -> void:
			var tier_name: String = tr(Recruiting.tiers().name_key(tier))
			push(Headline.new("NEWS_DRIVER_PROMOTED", [tier_name]))
	)
	EventBus.hq_upgraded.connect(
		func(level: int) -> void:
			push(Headline.new("NEWS_HQ_UPGRADED", [tr(Headquarters.rules().name_key(level))]))
	)
	# Hegemonía (HU-56): rivales vencidos, comprados y la ciudad ganada.
	EventBus.rival_defeated.connect(
		func(company: int) -> void:
			push(Headline.new("NEWS_RIVAL_DEFEATED", [_rival_name(company)]))
	)
	EventBus.rival_bought.connect(
		func(company: int, _cars: int) -> void:
			push(Headline.new("NEWS_RIVAL_BOUGHT", [_rival_name(company)]))
	)
	EventBus.city_won.connect(func() -> void: push(Headline.new("NEWS_CITY_WON")))
	# Trampas de Salgado (HU-42): el rumor avisa antes y luego se cuenta cómo terminó.
	EventBus.trick_rumor.connect(
		func(kind: int) -> void: push(Headline.new("NEWS_TRICK_RUMOR_" + _trick_name(kind)))
	)
	EventBus.trick_landed.connect(
		func(kind: int, defended: bool) -> void:
			push(
				Headline.new(
					"NEWS_TRICK_BLOCKED" if defended else "NEWS_TRICK_" + _trick_name(kind)
				)
			)
	)
	_wire_city_race()
	EventBus.rival_bought_shop.connect(
		func(shop_id: String, company: int) -> void:
			var shop: String = tr(Shops.catalog.find(shop_id).name_key)
			push(Headline.new("NEWS_RIVAL_SHOP", [_rival_name(company), shop]))
	)


## Lucha por la ciudad (HU-77 a HU-79): negocios entre rivales, peligro, derrota y fundación.
func _wire_city_race() -> void:
	EventBus.rival_took_shop.connect(
		func(shop_id: String, taker: int, victim: int) -> void:
			var shop: String = tr(Shops.catalog.find(shop_id).name_key)
			push(
				Headline.new(
					"NEWS_RIVAL_TOOK_SHOP", [_rival_name(taker), shop, _rival_name(victim)]
				)
			)
	)
	EventBus.player_in_danger.connect(
		func(days_left: int) -> void: push(Headline.new("NEWS_PLAYER_DANGER", [days_left]))
	)
	EventBus.city_lost.connect(func() -> void: push(Headline.new("NEWS_CITY_LOST")))
	EventBus.company_founded.connect(
		func(company_name: String) -> void:
			push(Headline.new("NEWS_COMPANY_FOUNDED", [company_name]))
	)


## Noticiero vacío (partida nueva o al cargar).
func start() -> void:
	var section: Dictionary = Config.get_section("news")
	var fillers: Array[String] = []
	var list: Variant = section.get("fillers")
	if list is Array:
		var keys: Array = list
		for key: Variant in keys:
			if key is String:
				fillers.append(key)
	_feed = NewsFeed.new(fillers, int(Config.get_float("news", "max_queued")))
	_leader = RivalScore.Leader.TIED
	_rush = false


## Cambia el azar de los titulares de relleno (las pruebas pasan uno con semilla).
func set_rng(rng: RandomNumberGenerator) -> void:
	_rng = rng


## Agrega una noticia a la cola.
func push(headline: Headline) -> void:
	_feed.push(headline)


## Cuántas noticias esperan.
func pending() -> int:
	return _feed.pending()


## Texto del siguiente titular, ya traducido; vacío si no hay ninguno. Con noticiero propio
## (HU-51), a veces sale una noticia a favor en lugar de un relleno.
func next_text() -> String:
	var headline: Headline = _own_headline()
	if headline == null:
		headline = _feed.next(_rng)
	if headline == null:
		return ""
	var text: String = tr(headline.key).replace("{name}", GameState.player_name)
	return text % headline.args if not headline.args.is_empty() else text


func _on_weather_changed(_raining: bool, rush: bool) -> void:
	if rush and not _rush:
		push(Headline.new("NEWS_RUSH"))
	_rush = rush


func _on_rival_score(mine: int, theirs: int) -> void:
	var leader: RivalScore.Leader = RivalScore.Leader.TIED
	if mine != theirs:
		leader = RivalScore.Leader.PLAYER if mine > theirs else RivalScore.Leader.RIVAL
	if leader == _leader:
		return
	_leader = leader
	if leader == RivalScore.Leader.PLAYER:
		push(Headline.new("NEWS_PLAYER_AHEAD"))
	elif leader == RivalScore.Leader.RIVAL:
		push(Headline.new("NEWS_RIVAL_AHEAD", [_rival_name(Rivals.top_company())]))


func _on_leveled_up(_level: int, new_stage: bool) -> void:
	if not new_stage:
		return
	push(Headline.new("NEWS_NEW_TITLE", [Progress.stage_text("TITLE")]))
	# Empresas que llegan a la ciudad en esta etapa (HU-79).
	var stage: int = Progress.stage()
	for rival: RivalCompany in Rivals.companies():
		if rival.taxis_for_stage(stage) > 0 and rival.taxis_for_stage(stage - 1) == 0:
			push(Headline.new("NEWS_COMPANY_ARRIVED", [tr(rival.name_key), rival.founded_year]))


## Barrio ganado o perdido (HU-35).
func _on_zone_owner_changed(district: int, owner: int, previous: int) -> void:
	var name_key: String = World.district_map.district(district).name_key
	if owner == ZoneBoard.Owner.PLAYER:
		push(Headline.new("NEWS_ZONE_WON", [tr(name_key)]))
	elif ZoneBoard.rival_of(previous) >= 0 and ZoneBoard.rival_of(owner) >= 0:
		var taker: String = _rival_name(ZoneBoard.rival_of(owner))
		var victim: String = _rival_name(ZoneBoard.rival_of(previous))
		push(Headline.new("NEWS_ZONE_RIVAL_TAKEN", [taker, tr(name_key), victim]))
	elif previous != ZoneBoard.Owner.PLAYER:
		return
	elif ZoneBoard.rival_of(owner) >= 0:
		var who: String = _rival_name(ZoneBoard.rival_of(owner))
		push(Headline.new("NEWS_ZONE_LOST", [who, tr(name_key)]))
	else:
		push(Headline.new("NEWS_ZONE_FADED", [tr(name_key)]))


## Nombre de la empresa rival index (HU-55).
func _trick_name(kind: int) -> String:
	return RivalTrick.Kind.keys()[clampi(kind, 0, RivalTrick.Kind.size() - 1)]


func _rival_name(index: int) -> String:
	var rival: RivalCompany = Rivals.company(index)
	return "" if rival == null else tr(rival.name_key)


## Pasajero en disputa (HU-47): el titular cuenta quién llegó primero.
func _on_order_taken(_order: Order, company: String, contested: bool) -> void:
	if not contested:
		return
	push(Headline.new("NEWS_RACE_WON" if company == Fleet.COMPANY else "NEWS_RACE_LOST"))


## Noticia a favor del noticiero propio (HU-51): solo si no hay noticias en cola y con la
## probabilidad del efecto "news". null si no toca.
func _own_headline() -> Headline:
	var chance: float = Shops.effect("news")
	if chance <= 0.0 or pending() > 0 or _rng.randf() >= chance:
		return null
	var keys: Variant = Config.get_section("news").get("own_fillers", [])
	if not keys is Array or (keys as Array).is_empty():
		return null
	var list: Array = keys
	return Headline.new(str(list[_rng.randi_range(0, list.size() - 1)]))
