extends Node
## Gestor del prestigio (HU-62): con la ciudad ganada, vender la empresa (más Influencia y la
## ciudad vuelve a empezar) o dejarla a un CEO (menos Influencia y un ingreso pasivo que sigue
## en la ciudad nueva). Se conservan nivel, título, colección, familia, vivienda, historia,
## lingotes e Influencia.
##
## Flujo: HeadquartersPanel -> sell()/delegate() -> Prestige -> PrestigeRules (core) ->
## reinicio de los gestores de la ciudad -> EventBus.city_left.

## Segundos de un minuto: el ingreso de las ciudades delegadas va por minuto.
const MINUTE_S: float = 60.0

var _rules: PrestigeRules = PrestigeRules.new()
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rules = PrestigeRules.from_dict(Config.get_section("prestige"))
	_rng.randomize()
	EventBus.sim_ticked.connect(advance)
	start()


## Partida nueva: sin Influencia ni ciudades dejadas atrás.
func start() -> void:
	restore(0, 0, 0, 0.0)


## Carga lo guardado (lo usa SaveGame). Valores raros vuelven a cero.
func restore(influence: int, sold: int, delegated: int, income: float) -> void:
	GameState.influence = maxi(influence, 0)
	GameState.cities_sold = maxi(sold, 0)
	GameState.cities_delegated = maxi(delegated, 0)
	GameState.delegated_income = maxf(income, 0.0)
	EventBus.influence_changed.emit(GameState.influence)


## Reglas del prestigio.
func rules() -> PrestigeRules:
	return _rules


## Cambia el azar de los pedidos de la ciudad nueva (las pruebas pasan uno con semilla).
func set_rng(rng: RandomNumberGenerator) -> void:
	_rng = rng


## Valor actual de la empresa en esta ciudad.
func company_value() -> float:
	var shop_levels: int = 0
	for spec: ShopSpec in Shops.catalog.shops():
		shop_levels += Shops.level(spec.id)
	var districts: int = Zones.board().player_count() if Zones.board() != null else 0
	return _rules.company_value(
		GameState.money.to_float(), GameState.fleet_cars, shop_levels, districts, GameState.hq_level
	)


## Influencia que daría vender ahora.
func sale_offer() -> int:
	return _rules.sale_influence(company_value())


## Influencia que daría delegar ahora.
func delegate_offer() -> int:
	return _rules.delegate_influence(company_value())


## Ingreso por minuto que dejaría delegar ahora.
func delegate_income_offer() -> float:
	return _rules.delegate_income(company_value())


## true si la ciudad está ganada y se puede vender o delegar.
func can_leave() -> bool:
	return GameState.city_won and not Trips.has_active_trip()


## Comando: vender la empresa. Da la Influencia y la ciudad vuelve a empezar.
func sell() -> bool:
	if not can_leave():
		return false
	var gained: int = sale_offer()
	GameState.cities_sold += 1
	_leave(gained, true)
	return true


## Comando: dejar la empresa a un CEO. Da menos Influencia y suma el ingreso pasivo.
func delegate() -> bool:
	if not can_leave():
		return false
	var gained: int = delegate_offer()
	GameState.delegated_income += delegate_income_offer()
	GameState.cities_delegated += 1
	_leave(gained, false)
	return true


## Paga el ingreso de las ciudades delegadas por seconds de juego.
func advance(seconds: float) -> void:
	if GameState.delegated_income <= 0.0 or seconds <= 0.0:
		return
	GameState.add_money(BigNumber.from_float(GameState.delegated_income * seconds / MINUTE_S))


func _leave(gained: int, sold: bool) -> void:
	GameState.influence += gained
	_reset_city()
	EventBus.influence_changed.emit(GameState.influence)
	EventBus.city_left.emit(sold, gained)


## La ciudad vuelve a como estaba al empezar: taxi, dinero, flotilla, sede, negocios,
## propiedades, barrios y rivales. Lo personal no se toca.
func _reset_city() -> void:
	Garage.start()
	Economy.start()
	GameState.add_money(BigNumber.from_float(InfluenceBonuses.start_money()))
	Fleet.start()
	Headquarters.start()
	Company.start()
	Rentals.start()
	Shops.start()
	RivalShops.start()
	Rivals.start()
	Zones.start()
	Hegemony.start()
	Tricks.start()
	PriceWars.start()
	Duels.start()
	Retention.start()
	Tender.start()
	CityNews.start()
	Orders.start(_rng)
	Trips.start()
	Driving.place_taxi(World.taxi_start_node)
