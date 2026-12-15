class_name DistrictMap
extends RefCounted
## Barrios de la ciudad (HU-34): a qué barrio pertenece cada esquina de la cuadrícula.
##
## Se arma desde data/city/districts.json. Cada esquina debe pertenecer a un solo barrio;
## errors() dice qué falta o sobra.

const NO_DISTRICT: int = -1

var columns: int
var rows: int
var _districts: Array[District] = []
## Índice del barrio de cada esquina, fila por fila (columna + fila × columns).
var _cells: PackedInt32Array = PackedInt32Array()
var _errors: Array[String] = []


func _init(p_columns: int, p_rows: int, districts: Array[District]) -> void:
	columns = p_columns
	rows = p_rows
	_districts = districts
	_build()


## Crea el mapa de barrios para una cuadrícula de columns × rows esquinas.
static func from_dict(data: Dictionary, p_columns: int, p_rows: int) -> DistrictMap:
	var districts: Array[District] = []
	var bad: int = 0
	var list: Array = data.get("districts", [])
	for raw: Variant in list:
		var district: District = District.from_dict(raw if raw is Dictionary else {})
		if district == null:
			bad += 1
		else:
			districts.append(district)
	var result: DistrictMap = DistrictMap.new(p_columns, p_rows, districts)
	for i: int in bad:
		result._errors.append("barrio con datos inválidos")
	return result


## Cantidad de barrios.
func size() -> int:
	return _districts.size()


## Barrio número index; null si no existe.
func district(index: int) -> District:
	if index < 0 or index >= _districts.size():
		return null
	return _districts[index]


## Índice del barrio de la esquina (columna, fila); NO_DISTRICT si está fuera o sin barrio.
func index_at(cell: Vector2i) -> int:
	if cell.x < 0 or cell.y < 0 or cell.x >= columns or cell.y >= rows:
		return NO_DISTRICT
	return _cells[cell.x + cell.y * columns]


## Barrio de la esquina (columna, fila); null si no tiene.
func district_at(cell: Vector2i) -> District:
	return district(index_at(cell))


## Índice del barrio con ese id; NO_DISTRICT si no existe.
func index_of(district_id: String) -> int:
	for i: int in _districts.size():
		if _districts[i].id == district_id:
			return i
	return NO_DISTRICT


## Problemas del mapa: esquinas sin barrio, esquinas en dos barrios, ids repetidos.
func errors() -> Array[String]:
	return _errors.duplicate()


func _build() -> void:
	_cells.resize(columns * rows)
	_cells.fill(NO_DISTRICT)
	var seen: Dictionary = {}
	for i: int in _districts.size():
		var item: District = _districts[i]
		if seen.has(item.id):
			_errors.append("barrio repetido: %s" % item.id)
		seen[item.id] = true
		_mark(i, item)
	for index: int in _cells.size():
		if _cells[index] == NO_DISTRICT:
			_errors.append(
				"esquina sin barrio: %d,%d" % [index % columns, int(index / float(columns))]
			)


func _mark(index: int, item: District) -> void:
	for y: int in range(item.from_cell.y, mini(item.to_cell.y, rows - 1) + 1):
		for x: int in range(item.from_cell.x, mini(item.to_cell.x, columns - 1) + 1):
			var slot: int = x + y * columns
			if _cells[slot] != NO_DISTRICT:
				_errors.append("esquina en dos barrios: %d,%d" % [x, y])
			else:
				_cells[slot] = index
	if item.to_cell.x >= columns or item.to_cell.y >= rows:
		_errors.append("barrio fuera del mapa: %s" % item.id)
