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
## Flotilla. Solo la cambia el gestor Fleet.
var has_second_car: bool = false
## Contrato del conductor; null si no hay conductor.
var driver_contract: DriverContract = null
## El conductor trabajando (dónde está y su trabajo en curso); null si no hay conductor.
var driver_agent: DriverAgent = null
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
