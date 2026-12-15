class_name ChauffeurRules
extends RefCounted
## Reglas del conductor para el taxi del jugador (HU-54): cuándo se abre y dónde queda cada
## conductor (en un carro de la flotilla, en el taxi del jugador o esperando en el garaje).

## Dónde va un conductor contratado.
enum Seat { FLEET, OWN_TAXI, RESTING }

var min_stage: int = 0
var min_drivers: int = 0


func _init(p_min_stage: int = 0, p_min_drivers: int = 0) -> void:
	min_stage = p_min_stage
	min_drivers = p_min_drivers


## Lee [chauffeur] de config; null si está mal formado.
static func from_dict(data: Dictionary) -> ChauffeurRules:
	var stage: Variant = data.get("min_stage")
	var drivers: Variant = data.get("min_drivers")
	if not (stage is int or stage is float) or not (drivers is int or drivers is float):
		return null
	if stage < 0 or drivers < 0:
		return null
	return ChauffeurRules.new(int(stage), int(drivers))


## true si con esa etapa de carrera y esos conductores ya se puede dar el taxi a un conductor.
func is_unlocked(stage: int, drivers: int) -> bool:
	return stage >= min_stage and drivers >= min_drivers


## true si seat es un valor válido de Seat (para leer guardados).
static func is_valid_seat(seat: int) -> bool:
	return seat >= Seat.FLEET and seat <= Seat.RESTING


## Dónde queda el conductor del taxi del jugador cuando el jugador vuelve a manejar: en un
## carro de la flotilla si hay uno libre; si no, espera en el garaje.
static func seat_after_return(fleet_cars: int, fleet_drivers: int) -> Seat:
	return Seat.FLEET if fleet_drivers < fleet_cars else Seat.RESTING
