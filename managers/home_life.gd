extends Node
## Efectos de la vivienda (HU-57): según el barrio donde vive el personaje, qué tan cerca está
## de la sede, las mejoras de la casa y si la tiene descuidada (renta sin pagar).
##
## Flujo: Fleet/Progress preguntan fleet_bonus()/xp_penalty(); city_day_ended -> la
## reputación del día -> Trips.change_reputation -> EventBus.


func _ready() -> void:
	assert(
		HomeEffects.is_valid_settings(_settings()),
		"[housing.effects] mal formado en config/balance.json"
	)
	EventBus.city_day_ended.connect(_on_day_ended)
	# La vivienda y la oficina en casa cambian el rendimiento de los conductores.
	EventBus.home_changed.connect(func(_id: String) -> void: Fleet.apply_company())
	EventBus.home_upgraded.connect(func(_id: String, _level: int) -> void: Fleet.apply_company())


## Efectos de la vivienda actual.
func effects() -> HomeEffects:
	var home: HomeSpec = Housing.current_home()
	var home_node: int = home.node if home != null else World.taxi_start_node
	var hq_node: int = int(Config.get_float("headquarters", "node"))
	return HomeEffects.evaluate(
		_settings(), _cell(home_node), _cell(hq_node), _area(home_node), GameState.home_rent_debt
	)


## Rendimiento extra de la flotilla: vivir cerca de la sede y la oficina en casa.
func fleet_bonus() -> float:
	return (
		effects().fleet_bonus()
		+ Housing.upgrade_tree().bonus(UpgradeTrack.Stat.DISPATCH, GameState.home_upgrades)
	)


## Experiencia que se pierde por la casa descuidada.
func xp_penalty() -> float:
	return effects().xp_penalty()


## true si la bolsa sigue cerrada: hay que dominar [stocks.cities_needed] ciudades.
func stocks_locked() -> bool:
	var won: int = 1 if GameState.city_won else 0
	return won < int(Config.get_float("stocks", "cities_needed"))


func _on_day_ended() -> void:
	var delta: int = effects().reputation_per_day()
	if delta != 0:
		Trips.change_reputation(delta)
		EventBus.home_reputation.emit(delta)


func _area(node_id: int) -> HomeEffects.Area:
	var district: int = World.district_map.index_at(World.city_graph.node_position(node_id))
	var owner: int = Zones.board().owner(district)
	if owner == ZoneBoard.Owner.PLAYER:
		return HomeEffects.Area.MINE
	if ZoneBoard.rival_of(owner) >= 0:
		return HomeEffects.Area.RIVAL
	return HomeEffects.Area.FREE


## Posición del cruce en cuadras (para medir qué tan cerca está la casa de la sede).
func _cell(node_id: int) -> Vector2i:
	var blocks: Vector2 = World.city_graph.node_position(node_id) / World.city_layout.block_px
	return Vector2i(blocks.round())


func _settings() -> Dictionary:
	var section: Dictionary = Config.get_section("housing")
	var raw: Variant = section.get("effects")
	return raw if raw is Dictionary else {}
