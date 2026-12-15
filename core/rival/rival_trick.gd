class_name RivalTrick
extends RefCounted
## Una trampa de Salgado (HU-42): primero llega el rumor y, pasados unos días de juego, la
## trampa cae salvo que el jugador se haya defendido a tiempo. Reseñas falsas (baja la
## reputación), robo de un conductor (se lleva uno) y denuncia (cierra un negocio unos días).

enum Kind { NONE, FAKE_REVIEWS, POACH_DRIVER, LAWSUIT }

var kind: Kind = Kind.NONE
## Días de juego que faltan para que caiga.
var days_left: int = 0
## true si el jugador ya compró la defensa.
var defended: bool = false
## Negocio denunciado (solo LAWSUIT).
var target: String = ""


func _init(p_kind: Kind = Kind.NONE, p_days_left: int = 0, p_target: String = "") -> void:
	kind = p_kind
	days_left = maxi(p_days_left, 0)
	target = p_target


## Trampa del día: con probabilidad chance, una al azar de las posibles; NONE si no hay.
static func pick(options: Array[Kind], chance: float, rng: RandomNumberGenerator) -> Kind:
	if options.is_empty() or rng.randf_range(0.0, 1.0) >= clampf(chance, 0.0, 1.0):
		return Kind.NONE
	return options[rng.randi_range(0, options.size() - 1)]


## Reputación que quitan las reseñas falsas: loss, pero nunca más de max_fraction de la que hay.
static func reputation_loss(reputation: int, loss: int, max_fraction: float) -> int:
	var cap: int = floori(maxi(reputation, 0) * clampf(max_fraction, 0.0, 1.0))
	return clampi(loss, 0, cap)


## Lo que cuesta la defensa de kind. settings es la sección [tricks]; salary_per_hour y
## drivers sirven para el bono de lealtad (se paga a cada conductor).
static func defense_cost(
	trick_kind: Kind, settings: Dictionary, salary_per_hour: float, drivers: int
) -> float:
	match trick_kind:
		Kind.FAKE_REVIEWS:
			return maxf(float(settings.get("ad_cost", 0.0)), 0.0)
		Kind.POACH_DRIVER:
			var hours: float = maxf(float(settings.get("loyalty_hours", 0.0)), 0.0)
			return hours * maxf(salary_per_hour, 0.0) * maxi(drivers, 1)
		Kind.LAWSUIT:
			return maxf(float(settings.get("lawyer_cost", 0.0)), 0.0)
	return 0.0


## Pasa un día: true si la trampa cae hoy.
func end_day() -> bool:
	days_left = maxi(days_left - 1, 0)
	return days_left == 0


## Diccionario para el guardado.
func to_dict() -> Dictionary:
	return {"kind": kind, "days_left": days_left, "defended": defended, "target": target}


## Lee una trampa del guardado; null si está mal formada.
static func from_dict(data: Dictionary) -> RivalTrick:
	var raw_kind: Variant = data.get("kind")
	var raw_days: Variant = data.get("days_left")
	if not (raw_kind is int or raw_kind is float) or not (raw_days is int or raw_days is float):
		return null
	var value: int = int(raw_kind)
	if value <= Kind.NONE or value > Kind.LAWSUIT:
		return null
	if not data.get("defended") is bool or not data.get("target") is String:
		return null
	var trick: RivalTrick = RivalTrick.new(value as Kind, int(raw_days), data["target"])
	trick.defended = data["defended"]
	return trick
