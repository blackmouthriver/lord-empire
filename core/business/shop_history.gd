class_name ShopHistory
extends RefCounted
## Ganancia por día de cada negocio (HU-80): lo que va de hoy y los últimos días cerrados, para
## el gráfico del panel de negocios.

## Negocio -> ganancia de hoy.
var today: Dictionary[String, float] = {}
## Negocio -> ganancias de los días cerrados (el más viejo primero).
var days: Dictionary[String, Array] = {}


## Suma amount (puede ser negativo) a la ganancia de hoy del negocio.
func add(shop_id: String, amount: float) -> void:
	today[shop_id] = today.get(shop_id, 0.0) + amount


## Cierra el día: lo de hoy pasa a la lista, que guarda como mucho keep días.
func end_day(keep: int) -> void:
	for shop_id: String in today:
		var list: Array = days.get(shop_id, [])
		list.append(today[shop_id])
		while list.size() > maxi(keep, 1):
			list.pop_front()
		days[shop_id] = list
	today.clear()


## Ganancias del negocio: días cerrados y, al final, lo de hoy.
func series(shop_id: String) -> Array[float]:
	var result: Array[float] = []
	for value: Variant in days.get(shop_id, []):
		result.append(float(value))
	result.append(today.get(shop_id, 0.0))
	return result


## Diccionario para guardar.
func to_dict() -> Dictionary:
	return {"today": today.duplicate(), "days": days.duplicate(true)}


## Lee lo guardado; null si está mal formado.
static func from_dict(data: Dictionary) -> ShopHistory:
	var raw_today: Variant = data.get("today")
	var raw_days: Variant = data.get("days")
	if not raw_today is Dictionary or not raw_days is Dictionary:
		return null
	var history: ShopHistory = ShopHistory.new()
	for key: Variant in raw_today:
		if not SaveFields.is_number(raw_today[key]):
			return null
		history.today[str(key)] = float(raw_today[key])
	for key: Variant in raw_days:
		var list: Variant = raw_days[key]
		if not list is Array:
			return null
		var values: Array = []
		for value: Variant in list:
			if not SaveFields.is_number(value):
				return null
			values.append(float(value))
		history.days[str(key)] = values
	return history
