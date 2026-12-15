class_name FleetDriver
extends RefCounted
## Un conductor contratado en la partida (HU-22): su contrato, su DriverAgent y por dónde va
## para dibujarlo en el mapa.

var contract: DriverContract
var agent: DriverAgent
## Recorrido del viaje en curso para dibujar el taxi; null si está quieto.
var walker: RouteWalker = null
## Dónde está quieto cuando no tiene viaje.
var rest_position: Vector2 = Vector2.ZERO
## Nombre, nivel y viajes del conductor (HU-52).
var profile: DriverProfile = DriverProfile.new()
## Desgaste de las piezas de su taxi (HU-53): id de pieza -> 0 a 1. Vacío = taxi nuevo.
var wears: Dictionary[String, float] = {}
## true si su taxi está dañado: no trabaja hasta repararlo.
var broken: bool = false
## Dónde va (HU-54): en un carro de la flotilla, en el taxi del jugador o esperando en el garaje.
var seat: ChauffeurRules.Seat = ChauffeurRules.Seat.FLEET


func _init(p_contract: DriverContract, p_agent: DriverAgent) -> void:
	contract = p_contract
	agent = p_agent


## true si sale a trabajar: su taxi no está dañado y no está esperando en el garaje.
func works() -> bool:
	return not broken and seat != ChauffeurRules.Seat.RESTING
