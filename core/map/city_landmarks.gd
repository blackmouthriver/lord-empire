class_name CityLandmarks
extends RefCounted
## Lugares reconocibles y avenidas con nombre del mapa (HU-74): Chapultepec, el Ángel, Bellas
## Artes, el Zócalo, Reforma, Insurgentes…
##
## Se arma desde data/city/landmarks.json. Un lugar ocupa una o varias manzanas (la celda de la
## esquina de arriba a la izquierda de cada manzana); su dibujo va en la primera. Una avenida
## es una fila o una columna entera de la cuadrícula. errors() dice qué datos están mal.

const NO_INDEX: int = -1


## Un lugar reconocible del mapa.
class Landmark:
	extends RefCounted
	var id: String = ""
	var name_key: String = ""
	var texture: String = ""
	var cells: Array[Vector2i] = []


## Una avenida con nombre: fila (horizontal) o columna (vertical) de la cuadrícula.
class Avenue:
	extends RefCounted
	var id: String = ""
	var name_key: String = ""
	var horizontal: bool = true
	var index: int = 0


var _landmarks: Array[Landmark] = []
var _avenues: Array[Avenue] = []
## Índice del lugar en cada manzana ocupada.
var _by_cell: Dictionary[Vector2i, int] = {}
var _errors: Array[String] = []


## Lee los lugares y avenidas para una cuadrícula de columns × rows esquinas.
static func from_dict(data: Dictionary, columns: int, rows: int) -> CityLandmarks:
	var result: CityLandmarks = CityLandmarks.new()
	var landmark_list: Array = data.get("landmarks", [])
	for raw: Variant in landmark_list:
		result._add_landmark(raw if raw is Dictionary else {}, columns, rows)
	var avenue_list: Array = data.get("avenues", [])
	for raw: Variant in avenue_list:
		result._add_avenue(raw if raw is Dictionary else {}, columns, rows)
	return result


## Lugares en el orden del archivo.
func landmarks() -> Array[Landmark]:
	return _landmarks


## Avenidas en el orden del archivo.
func avenues() -> Array[Avenue]:
	return _avenues


## Lugar que ocupa la manzana cell; null si no hay ninguno.
func landmark_at(cell: Vector2i) -> Landmark:
	var index: int = _by_cell.get(cell, NO_INDEX)
	return null if index == NO_INDEX else _landmarks[index]


## Problemas encontrados al leer los datos; vacío si todo está bien.
func errors() -> Array[String]:
	return _errors


func _add_landmark(data: Dictionary, columns: int, rows: int) -> void:
	var landmark: Landmark = Landmark.new()
	landmark.id = str(data.get("id", ""))
	landmark.name_key = str(data.get("name_key", ""))
	landmark.texture = str(data.get("texture", ""))
	var raw_cells: Array = data.get("cells", [])
	for raw: Variant in raw_cells:
		var cell: Vector2i = _cell_from(raw)
		# Una manzana va de la esquina cell a la de abajo a la derecha: no cabe en la última fila
		# ni en la última columna.
		if cell.x < 0 or cell.y < 0 or cell.x >= columns - 1 or cell.y >= rows - 1:
			_errors.append("%s: manzana fuera del mapa %s" % [landmark.id, cell])
		elif _by_cell.has(cell):
			_errors.append("%s: manzana repetida %s" % [landmark.id, cell])
		else:
			landmark.cells.append(cell)
	if landmark.id.is_empty() or landmark.cells.is_empty():
		_errors.append("lugar con datos inválidos")
		return
	for cell: Vector2i in landmark.cells:
		_by_cell[cell] = _landmarks.size()
	_landmarks.append(landmark)


func _add_avenue(data: Dictionary, columns: int, rows: int) -> void:
	var avenue: Avenue = Avenue.new()
	avenue.id = str(data.get("id", ""))
	avenue.name_key = str(data.get("name_key", ""))
	avenue.horizontal = str(data.get("axis", "row")) == "row"
	avenue.index = int(data.get("index", NO_INDEX))
	var limit: int = rows if avenue.horizontal else columns
	if avenue.id.is_empty() or avenue.index < 0 or avenue.index >= limit:
		_errors.append("avenida con datos inválidos: %s" % avenue.id)
		return
	_avenues.append(avenue)


static func _cell_from(raw: Variant) -> Vector2i:
	if raw is Array and (raw as Array).size() == 2:
		var pair: Array = raw
		return Vector2i(int(pair[0]), int(pair[1]))
	return Vector2i(NO_INDEX, NO_INDEX)
