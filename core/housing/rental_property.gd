class_name RentalProperty
extends RefCounted
## Una propiedad comprada para arrendar (HU-40): su valor, si tiene administrador, los
## servicios sin pagar, el evento de inquilino pendiente y cómo va el arriendo.
##
## Las reglas reciben la configuración ([properties]) y el azar como parámetros.

## Evento de inquilino pendiente de decisión.
enum Event { NONE, NO_PAY, DAMAGE, RENEW }
## Decisiones posibles: la primera es la prudente y la segunda la arriesgada de cada evento.
enum Choice { WAIT, EVICT, REPAIR, IGNORE, ACCEPT, RAISE }

const EVENT_MAX: int = Event.RENEW

var value: float = 0.0
var admin: bool = false
var unpaid_services: float = 0.0
var unpaid_days: int = 0
var event: Event = Event.NONE
## Multiplicador del arriendo (sube al renovar subiendo el precio).
var rent_factor: float = 1.0
## Días que faltan para que llegue un inquilino nuevo.
var vacant_days: int = 0


func _init(p_value: float = 0.0) -> void:
	value = maxf(p_value, 0.0)


## Cierra un día de juego: devuelve el arriendo cobrado y suma los servicios. Con
## administrador los servicios (y su sueldo) se pagan solos con paid_services; si no, se
## acumulan y, pasados max_unpaid_days días, la propiedad pierde valor. Puede salir un evento.
func end_day(
	rent_per_day: float, services_per_day: float, settings: Dictionary, rng: RandomNumberGenerator
) -> float:
	var rent: float = 0.0
	if vacant_days > 0:
		vacant_days -= 1
	elif event != Event.NO_PAY:
		rent = rent_per_day * rent_factor
	if not admin:
		unpaid_services += maxf(services_per_day, 0.0)
		unpaid_days += 1
		if unpaid_days > int(_num(settings, "max_unpaid_days")):
			value *= 1.0 - _num(settings, "value_loss_per_unpaid_day")
	if event == Event.NONE and vacant_days == 0:
		if rng.randf_range(0.0, 1.0) < _num(settings, "event_chance"):
			event = (rng.randi_range(Event.NO_PAY, EVENT_MAX)) as Event
	return rent


## Lo que cuesta al día con administrador: servicios más su sueldo (parte del arriendo).
static func admin_cost(rent_per_day: float, services_per_day: float, settings: Dictionary) -> float:
	return maxf(services_per_day, 0.0) + rent_per_day * _num(settings, "admin_fee_ratio")


## Paga los servicios pendientes; devuelve cuánto se pagó.
func pay_services() -> float:
	var paid: float = unpaid_services
	unpaid_services = 0.0
	unpaid_days = 0
	return paid


## true si choice responde al evento pendiente.
func fits(choice: Choice) -> bool:
	match event:
		Event.NO_PAY:
			return choice == Choice.WAIT or choice == Choice.EVICT
		Event.DAMAGE:
			return choice == Choice.REPAIR or choice == Choice.IGNORE
		Event.RENEW:
			return choice == Choice.ACCEPT or choice == Choice.RAISE
	return false


## Costo de la decisión choice (solo reparar cuesta).
func choice_cost(choice: Choice, settings: Dictionary) -> float:
	return value * _num(settings, "repair_ratio") if choice == Choice.REPAIR else 0.0


## Aplica la decisión al evento pendiente. false si no le corresponde.
func decide(choice: Choice, settings: Dictionary, rng: RandomNumberGenerator) -> bool:
	if not fits(choice):
		return false
	var roll: float = rng.randf_range(0.0, 1.0)
	event = Event.NONE
	match choice:
		Choice.WAIT:
			# El inquilino puede seguir sin pagar.
			if roll < _num(settings, "keep_not_paying_chance"):
				event = Event.NO_PAY
		Choice.EVICT:
			vacant_days = int(_num(settings, "evict_days"))
		Choice.IGNORE:
			value *= 1.0 - _num(settings, "damage_value_loss")
		Choice.RAISE:
			rent_factor *= 1.0 + _num(settings, "renew_raise")
			if roll < _num(settings, "leave_on_raise_chance"):
				vacant_days = int(_num(settings, "evict_days"))
	return true


## Precio de venta: parte del valor, más si el barrio es del jugador (plusvalía).
func sale_price(dominated: bool, settings: Dictionary) -> float:
	var bonus: float = _num(settings, "dominated_bonus") if dominated else 0.0
	return value * _num(settings, "sell_ratio") * (1.0 + bonus)


## Diccionario para guardar.
func to_dict() -> Dictionary:
	return {
		"value": value,
		"admin": admin,
		"unpaid_services": unpaid_services,
		"unpaid_days": unpaid_days,
		"event": event,
		"rent_factor": rent_factor,
		"vacant_days": vacant_days,
	}


## Lee lo guardado; null si está mal formado.
static func from_dict(data: Dictionary) -> RentalProperty:
	var numbers: Dictionary[String, float] = SaveFields.numbers(
		data, ["value", "unpaid_services", "unpaid_days", "event", "rent_factor", "vacant_days"]
	)
	if numbers.is_empty() or not data.get("admin") is bool:
		return null
	for key: String in numbers:
		if numbers[key] < 0.0:
			return null
	if numbers["event"] > EVENT_MAX:
		return null
	var property: RentalProperty = RentalProperty.new(numbers["value"])
	property.admin = data["admin"]
	property.unpaid_services = numbers["unpaid_services"]
	property.unpaid_days = int(numbers["unpaid_days"])
	property.event = int(numbers["event"]) as Event
	property.rent_factor = numbers["rent_factor"]
	property.vacant_days = int(numbers["vacant_days"])
	return property


static func _num(settings: Dictionary, key: String) -> float:
	var raw: Variant = settings.get(key, 0.0)
	return float(raw) if SaveFields.is_number(raw) else 0.0
