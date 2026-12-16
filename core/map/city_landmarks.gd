class_name CityLandmarks
extends RefCounted
## Lugares famosos de la ciudad (HU-74): el castillo de Chapultepec, Bellas Artes, el Zócalo… y
## las glorietas con monumento (el Ángel). Cada uno tiene su punto en el mapa y su tamaño en
## píxeles. Se arma desde las secciones "landmarks" y "glorietas" del mapa.


## Un lugar famoso o glorieta: dibujo, nombre, punto y tamaño.
class Landmark:
	extends RefCounted
	var id: String = ""
	var name_key: String = ""
	var texture: String = ""
	var at: Vector2 = Vector2.ZERO
	var size: float = 0.0


var _landmarks: Array[Landmark] = []
var _glorietas: Array[Landmark] = []
var _errors: Array[String] = []


## Lee los lugares y glorietas del mapa.
static func from_dict(data: Dictionary) -> CityLandmarks:
	var result: CityLandmarks = CityLandmarks.new()
	result._read(data.get("landmarks", []), result._landmarks)
	result._read(data.get("glorietas", []), result._glorietas)
	return result


## Lugares famosos en el orden del mapa.
func landmarks() -> Array[Landmark]:
	return _landmarks


## Glorietas con monumento en el orden del mapa.
func glorietas() -> Array[Landmark]:
	return _glorietas


## Problemas encontrados al leer los datos; vacío si todo está bien.
func errors() -> Array[String]:
	return _errors


func _read(raw_list: Variant, into: Array[Landmark]) -> void:
	if not raw_list is Array:
		_errors.append("lista de lugares inválida")
		return
	for raw: Variant in raw_list:
		var data: Dictionary = raw if raw is Dictionary else {}
		var landmark: Landmark = Landmark.new()
		landmark.id = str(data.get("id", ""))
		landmark.name_key = str(data.get("name_key", ""))
		landmark.texture = str(data.get("texture", ""))
		landmark.size = float(data.get("size", 0.0))
		var at: Variant = data.get("at")
		if (
			landmark.id.is_empty()
			or landmark.size <= 0.0
			or not at is Array
			or (at as Array).size() != 2
		):
			_errors.append("lugar con datos inválidos: %s" % landmark.id)
			continue
		landmark.at = Vector2(float(at[0]), float(at[1]))
		into.append(landmark)
