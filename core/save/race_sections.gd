class_name RaceSections
extends RefCounted
## Secciones opcionales del guardado del sprint 23: la lucha por la ciudad (HU-77, HU-78) y la
## fundación de la empresa del jugador (HU-79). Los guardados de antes no las traen y empiezan
## de cero.

## Días en peligro y derrotas del jugador.
var standing: PlayerStanding = PlayerStanding.new()
## Parte de la ciudad de cada empresa al cerrar el día anterior (para la flecha de tendencia).
var yesterday: PackedFloat32Array = PackedFloat32Array()
## Nombre, logo y día de la empresa del jugador.
var founding: CompanyFounding = CompanyFounding.new()


## Agrega sus secciones al diccionario del guardado.
func write(into: Dictionary) -> void:
	into["city_race"] = {"standing": standing.to_dict(), "yesterday": Array(yesterday)}
	into["founding"] = founding.to_dict()


## Lee sus secciones; false si alguna está mal formada.
func read(data: Dictionary) -> bool:
	return _read_race(data.get("city_race")) and _read_founding(data.get("founding"))


func _read_race(raw: Variant) -> bool:
	if raw == null:
		return true
	if not raw is Dictionary or not raw.get("standing") is Dictionary:
		return false
	var read_standing: PlayerStanding = PlayerStanding.from_dict(raw["standing"])
	var shares: Variant = raw.get("yesterday")
	if read_standing == null or not shares is Array:
		return false
	var values: PackedFloat32Array = PackedFloat32Array()
	for value: Variant in shares:
		if not SaveFields.is_number(value):
			return false
		values.append(clampf(float(value), 0.0, 1.0))
	standing = read_standing
	yesterday = values
	return true


func _read_founding(raw: Variant) -> bool:
	if raw == null:
		return true
	if not raw is Dictionary:
		return false
	var read_founding: CompanyFounding = CompanyFounding.from_dict(raw)
	if read_founding == null:
		return false
	founding = read_founding
	return true
