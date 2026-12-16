class_name GoalSections
extends RefCounted
## Secciones opcionales del guardado del sprint 22: pase de temporada (HU-66), logros con sus
## contadores (HU-67) y avatar del jugador (HU-81). Los guardados de antes no las traen y
## empiezan de cero.

## Pase: temporada (año × 12 + mes - 1; -1 = ninguna), puntos y niveles gratis cobrados.
var pass_season: int = -1
var pass_points: int = 0
var pass_claimed: Array[int] = []
## Logros cumplidos y contadores que miran (nombre -> valor).
var achievements_done: Array[String] = []
var achievement_stats: Dictionary = {}
## Avatar elegido; vacío = el de siempre.
var avatar_id: String = ""


## Agrega sus secciones al diccionario del guardado.
func write(into: Dictionary) -> void:
	into["season_pass"] = {
		"season": pass_season, "points": pass_points, "claimed": Array(pass_claimed)
	}
	into["achievements"] = {
		"done": Array(achievements_done), "stats": achievement_stats.duplicate()
	}
	into["avatar"] = {"id": avatar_id}


## Lee sus secciones; false si alguna está mal formada.
func read(data: Dictionary) -> bool:
	return (
		_read_pass(data.get("season_pass"))
		and _read_achievements(data.get("achievements"))
		and _read_avatar(data.get("avatar"))
	)


func _read_pass(raw: Variant) -> bool:
	if raw == null:
		return true
	if not raw is Dictionary:
		return false
	var season: Variant = raw.get("season")
	var points: Variant = raw.get("points")
	var claimed: Variant = raw.get("claimed")
	if not _is_number(season) or not _is_number(points) or not claimed is Array:
		return false
	pass_season = int(season)
	pass_points = maxi(int(points), 0)
	pass_claimed.clear()
	for level: Variant in claimed:
		if _is_number(level) and not pass_claimed.has(int(level)):
			pass_claimed.append(int(level))
	return true


func _read_achievements(raw: Variant) -> bool:
	if raw == null:
		return true
	if not raw is Dictionary:
		return false
	var done: Variant = raw.get("done")
	var stats: Variant = raw.get("stats")
	if not done is Array or not stats is Dictionary:
		return false
	achievements_done.clear()
	for id: Variant in done:
		if id is String and not achievements_done.has(id):
			achievements_done.append(id)
	achievement_stats.clear()
	for key: Variant in stats:
		var value: Variant = stats[key]
		if key is String and _is_number(value):
			achievement_stats[key] = maxf(float(value), 0.0)
	return true


func _read_avatar(raw: Variant) -> bool:
	if raw == null:
		return true
	if not raw is Dictionary or not raw.get("id") is String:
		return false
	avatar_id = raw.get("id")
	return true


static func _is_number(value: Variant) -> bool:
	return value is int or value is float
