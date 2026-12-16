class_name RivalPersonality
extends RefCounted
## Cómo juega una empresa rival (HU-23). Todos los rivales usan la misma regla que los
## conductores (DriverBrain); la personalidad cambia qué tan rápido deciden, cuánto descansan
## y qué pedidos aceptan. Por ejemplo, el agresivo toma cualquier viaje y el conservador solo
## los largos.

var id: String = ""
## Segundos entre una mirada al tablero y la siguiente.
var decision_s: float = 0.0
## Rendimiento de 0 a 1: más bajo = descansa más entre viajes.
var efficiency: float = 1.0
## Cuadras mínimas del viaje para que le interese.
var min_distance: int = 0
## Qué tanto pelea negocios (HU-77): multiplica la probabilidad de comprar o quitar uno.
var shop_aggression: float = 1.0


## Arma la personalidad id desde config; null si falta un dato o no tiene sentido.
static func from_dict(p_id: String, data: Dictionary) -> RivalPersonality:
	for key: String in ["decision_s", "efficiency", "min_distance"]:
		if not (data.get(key) is float or data.get(key) is int):
			return null
	var personality: RivalPersonality = RivalPersonality.new()
	personality.id = p_id
	personality.decision_s = data["decision_s"]
	personality.efficiency = data["efficiency"]
	var distance: float = data["min_distance"]
	personality.min_distance = int(distance)
	var aggression: Variant = data.get("shop_aggression", 1.0)
	if not SaveFields.is_number(aggression) or float(aggression) < 0.0:
		return null
	personality.shop_aggression = float(aggression)
	return personality if personality.is_valid() else null


## true si tiene id, decide en un tiempo positivo y el rendimiento está entre 0 y 1.
func is_valid() -> bool:
	if id.is_empty() or decision_s <= 0.0 or min_distance < 0:
		return false
	return efficiency > 0.0 and efficiency <= 1.0


## true si el rival tomaría order en el momento now. Juego limpio: el pedido debe llevar al
## menos min_age_s segundos en el tablero, así el jugador siempre lo ve primero, y nunca toma
## el viaje de un pasajero recurrente (HU-28).
func wants(order: Order, now: float, min_age_s: float) -> bool:
	if order == null or order.is_special() or now - order.created_at < min_age_s:
		return false
	return order.distance >= min_distance


## Ajustes para DriverAgent con esta personalidad.
func agent_settings(seconds_per_unit: float, fuel_cost_per_block: float) -> Dictionary:
	return {
		"decision_s": decision_s,
		"efficiency": efficiency,
		"seconds_per_unit": seconds_per_unit,
		"fuel_cost_per_block": fuel_cost_per_block,
		"late_ratio": 1.0,
	}
