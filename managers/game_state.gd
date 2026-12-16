extends Node
## Estado único de la partida. Solo los gestores lo cambian, mediante comandos.
##
## Guarda el dinero, el taxi, los pedidos, el viaje en curso, la reputación y la gasolina.
## Cada historia de usuario del MVP le agrega lo suyo.

var money: BigNumber = BigNumber.zero()
## Nivel y experiencia dentro del nivel. Solo los cambia el gestor Progress.
var level: int = 1
var xp: float = 0.0
## Nombre del personaje; vacío hasta que el jugador lo elige. Solo lo cambia el gestor Profile.
var player_name: String = ""
## Última intersección donde quedó el taxi. Solo la cambia el gestor Driving.
var taxi_node: int = 0
## Pedidos visibles en el mapa. Solo lo cambia el gestor Orders.
var order_board: OrderBoard = null
## Viaje en curso; null si el taxi está libre. Solo lo cambia el gestor Trips.
var active_trip: Trip = null
## Reputación del taxista (0 a 100). Solo la cambia el gestor Trips.
var reputation: int = 0
## Litros de gasolina en el tanque. Solo los cambia el gestor Economy.
var fuel: float = 0.0
## true si el taxi se quedó sin gasolina y espera la grúa.
var stranded: bool = false
## Hora (reloj del juego) de la última grúa gratis; -INF si nunca se usó.
var last_free_tow_at: float = -INF
## Flotilla (HU-22): carros para conductores y conductores contratados. Solo la cambia Fleet.
var fleet_cars: int = 0
var drivers: Array[FleetDriver] = []
## true si alguna vez se contrató un conductor (la primera vez se celebra).
var has_hired_before: bool = false
## Desgaste del taxi del jugador (0 a 1). Solo lo cambia el gestor Garage.
var wear: float = 0.0
## true si el taxi se averió y espera reparación.
var broken: bool = false
## Modelo del taxi que maneja el jugador ("" hasta que alquila uno). Solo lo cambia Garage.
var car_id: String = ""
## true si el taxi es propio (HU-19); false si es alquilado y paga renta.
var car_owned: bool = false
## Renta que no alcanzó a pagarse.
var rent_debt: float = 0.0
## Mejoras compradas del taxi propio (HU-20): id de rama -> nivel. Solo la cambia Garage.
var taxi_upgrades: Dictionary = {}
## Vivienda (HU-21): dónde vive, cuáles son suyas, deuda de renta y mejoras. Solo la cambia
## Housing.
var home_id: String = ""
var owned_homes: Array[String] = []
var home_rent_debt: float = 0.0
var home_upgrades: Dictionary = {}
## Historia (HU-09): si ya se vio el prólogo. Solo la cambia Story.
var prologue_seen: bool = false
## Rival (HU-23): taxis de Grupo Salgado en la calle y marcador del día. Solo los cambia Rivals.
var rival_taxis: Array[RivalTaxi] = []
var rival_score: RivalScore = RivalScore.new(1.0)
## Segundos de juego activo desde que empezó la partida (HU-24): de aquí salen la hora del día
## y el clima. Solo lo cambia Weather.
var game_time_s: float = 0.0
## Premios (HU-25): racha de la recompensa diaria y lingotes. Solo los cambia Rewards.
var daily_streak: DailyStreak = DailyStreak.new()
var gold_bars: int = 0
## Retos diarios (HU-26): día de calendario al que pertenecen y los retos. Solo los cambia
## Challenges.
var challenges_day: int = -1
var challenges: Array[Challenge] = []
## Pasajeros recurrentes (HU-28): id -> viajes especiales hechos, y viajes normales desde el
## último especial. Solo los cambia Passengers.
var passenger_progress: Dictionary = {}
var trips_since_special: int = 0
## Historia por capítulos (HU-29): capítulo actual, momento dentro de él y viajes desde el
## último momento. Solo los cambia Chapters.
var chapter_index: int = 0
var chapter_beat: int = 0
var chapter_trips: int = 0
## Mejoras de la empresa (HU-31): id de rama -> nivel. Solo las cambia Company.
var company_upgrades: Dictionary = {}
## Nivel de la sede de la empresa (HU-49): 0 garaje, 1 oficina, 2 edificio, 3 torre. Solo lo
## cambia Headquarters.
var hq_level: int = 0
## La alcaldía congeló la sede en el capítulo 4 (HU-44). Solo lo cambia Headquarters.
var hq_frozen: bool = false
## Garaje de colección (HU-45): carros ganados, colecciones ya premiadas y retos cumplidos.
## Solo los cambia Collection.
var collection_cars: Array[String] = []
var collection_sets: Array[String] = []
var collection_challenges: int = 0
## Calificación del servicio (HU-58): estrellas sumadas y viajes calificados. Solo los cambia
## Ratings.
var service_stars: int = 0
var service_count: int = 0
## Panadería (HU-32): estado (BakeryRules.State), deuda del préstamo y segundos sin pagar. Solo
## los cambia Business.
var bakery_state: int = 0
var bakery_loan_left: float = 0.0
var bakery_pending_s: float = 0.0
## Dominio por zonas (HU-35): viajes por barrio y dueños; segundos de ingreso sin pagar. Solo
## los cambia Zones.
var zone_board: ZoneBoard = null
var zone_pending_s: float = 0.0
## Negocios comprados (HU-37): id -> {"level": int, "price": ShopRules.Price}; segundos de
## ingreso sin pagar. Solo los cambia Shops.
var shops: Dictionary = {}
var shops_pending_s: float = 0.0
## Ganancia por día de cada negocio (HU-80). Solo la cambia Shops.
var shop_history: ShopHistory = ShopHistory.new()
## Hegemonía (HU-56): cómo va cada empresa rival, segundos del día de juego en curso y si el
## jugador ya ganó la ciudad. Solo los cambia Hegemony.
var rival_standings: Array[RivalStanding] = []
var hegemony_elapsed_s: float = 0.0
var city_won: bool = false
## Negocios de las empresas rivales (HU-61): id del negocio -> índice de la empresa. Solo los
## cambia RivalShops.
var rival_shops: Dictionary[String, int] = {}
## Propiedades para arrendar (HU-40): id -> RentalProperty, y segundos del día en curso. Solo
## los cambia Rentals.
var rentals: Dictionary[String, RentalProperty] = {}
var rentals_elapsed_s: float = 0.0
## Familia (HU-41): día de la última visita a doña Rosa y segundos que le quedan a su bono.
## Solo los cambia Family.
var rosa_last_visit_day: int = -1
var rosa_bonus_left_s: float = 0.0
## Trampas de Salgado (HU-42): la que viene (o null) y los negocios cerrados por denuncia
## (id -> días que faltan). Solo los cambia Tricks.
var rival_trick: RivalTrick = null
var closed_shops: Dictionary[String, int] = {}

## Prestigio (HU-62): Influencia, ciudades vendidas y delegadas, e ingreso por minuto de las
## delegadas.
var influence: int = 0
var cities_sold: int = 0
var cities_delegated: int = 0
var delegated_income: float = 0.0
## Bonos de Influencia comprados (HU-63): id -> nivel. Solo los cambia InfluenceBonuses.
var prestige_bonuses: Dictionary = {}
## Lingotes (HU-64): horas offline compradas, pinturas del taxi compradas y la elegida.
var gold_offline_hours: int = 0
var owned_paints: Array[String] = []
var taxi_paint: String = ""
## Pase de temporada (HU-66): temporada (año × 12 + mes - 1), puntos y niveles gratis cobrados.
## Solo los cambia SeasonPass.
var pass_season: int = -1
var pass_points: int = 0
var pass_claimed: Array[int] = []
## Logros (HU-67): cumplidos y contadores que miran. Solo los cambia Achievements.
var achievements_done: Array[String] = []
var achievement_stats: Dictionary = {}
## Avatar del jugador (HU-81). Solo lo cambia Profile.
var avatar_id: String = ""
## Lucha por la ciudad (HU-78): días en peligro y derrotas del jugador, y la parte de la ciudad
## de cada empresa al cerrar el día anterior. Solo los cambia CityRace.
var player_standing: PlayerStanding = PlayerStanding.new()
var share_yesterday: PackedFloat32Array = PackedFloat32Array()
## Fundación de la empresa del jugador (HU-79). Solo la cambia Founding.
var founding: CompanyFounding = CompanyFounding.new()


func add_money(amount: BigNumber) -> void:
	money = money.add(amount)
	EventBus.money_changed.emit(money)


## Gasta dinero solo si alcanza. Devuelve true si se hizo el gasto.
func try_spend(amount: BigNumber) -> bool:
	if not money.is_greater_or_equal(amount):
		return false
	money = money.subtract(amount)
	EventBus.money_changed.emit(money)
	return true
