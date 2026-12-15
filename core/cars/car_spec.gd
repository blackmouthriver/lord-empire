class_name CarSpec
extends RefCounted
## Datos de un modelo de taxi: lo que cuesta y cómo anda (HU-18).

## Identificador estable (se guarda en la partida).
var id: String = ""
## Clave del texto con el nombre del modelo.
var name_key: String = ""
## Pago de entrada al alquilarlo.
var entry_fee: float = 0.0
## Renta por minuto de juego activo.
var rent_per_minute: float = 0.0
## Segundos para recorrer una cuadra (menos = más rápido).
var seconds_per_unit: float = 1.0
var tank_liters: float = 1.0
## Litros por cuadra.
var fuel_per_unit: float = 0.0
## Desgaste que suma cada viaje (0 a 1).
var wear_per_trip: float = 0.0


## Arma el modelo desde config; null si falta un dato o no tiene sentido.
static func from_dict(data: Dictionary) -> CarSpec:
	var keys: Array[String] = [
		"entry_fee",
		"rent_per_minute",
		"seconds_per_unit",
		"tank_liters",
		"fuel_per_unit",
		"wear_per_trip"
	]
	for key: String in keys:
		if not (data.get(key) is float or data.get(key) is int):
			return null
	if not data.get("id") is String or not data.get("name_key") is String:
		return null
	var spec: CarSpec = CarSpec.new()
	spec.id = data["id"]
	spec.name_key = data["name_key"]
	spec.entry_fee = data["entry_fee"]
	spec.rent_per_minute = data["rent_per_minute"]
	spec.seconds_per_unit = data["seconds_per_unit"]
	spec.tank_liters = data["tank_liters"]
	spec.fuel_per_unit = data["fuel_per_unit"]
	spec.wear_per_trip = data["wear_per_trip"]
	return spec if spec.is_valid() else null


## true si los números tienen sentido (sin negativos ni ceros donde no van).
func is_valid() -> bool:
	return (
		not id.is_empty()
		and entry_fee >= 0.0
		and rent_per_minute >= 0.0
		and seconds_per_unit > 0.0
		and tank_liters > 0.0
		and fuel_per_unit >= 0.0
		and wear_per_trip >= 0.0
	)


## Copia independiente (para aplicarle mejoras sin tocar el original).
func copy() -> CarSpec:
	var spec: CarSpec = CarSpec.new()
	spec.id = id
	spec.name_key = name_key
	spec.entry_fee = entry_fee
	spec.rent_per_minute = rent_per_minute
	spec.seconds_per_unit = seconds_per_unit
	spec.tank_liters = tank_liters
	spec.fuel_per_unit = fuel_per_unit
	spec.wear_per_trip = wear_per_trip
	return spec


## Velocidad relativa a un modelo de referencia (1 = igual, 1.2 = 20 % más rápido).
func speed_ratio(reference_seconds_per_unit: float) -> float:
	return reference_seconds_per_unit / seconds_per_unit
