class_name AvatarCatalog
extends RefCounted
## Avatares del jugador (HU-81): hombres y mujeres con distinto tono de piel, pelo y ropa, con
## el estilo de la referencia de jhonnatan (gorra y chaqueta de mezclilla, cola de caballo y
## chaqueta rosa…). La ropa es la del taxista novato; al subir de etapa cambia por el traje de
## la etapa, pero la cara y el pelo siguen siendo los del avatar.

## Peinados que sabe dibujar el juego.
const HAIR_STYLES: Array[String] = ["cap", "short", "curly", "ponytail", "long", "bun"]


## Un avatar: cómo se ve.
class Look:
	extends RefCounted
	var id: String = ""
	var name_key: String = ""
	var female: bool = false
	var skin: Color = Color.WHITE
	var hair: Color = Color.BLACK
	var hair_style: String = "short"
	var jacket: Color = Color.WHITE
	var shirt: Color = Color.WHITE
	var pants: Color = Color.WHITE


var _looks: Array[Look] = []
var _default_id: String = ""


## Lee la sección avatars de config; null si algún avatar está mal o no hay ninguno.
static func from_dict(data: Dictionary) -> AvatarCatalog:
	var catalog: AvatarCatalog = AvatarCatalog.new()
	var list: Array = data.get("list", [])
	for raw: Variant in list:
		var look: Look = _look_from(raw)
		if look == null or catalog.find(look.id) != null:
			return null
		catalog._looks.append(look)
	if catalog._looks.is_empty():
		return null
	catalog._default_id = str(data.get("default", ""))
	if catalog.find(catalog._default_id) == null:
		catalog._default_id = catalog._looks[0].id
	return catalog


## Avatares en el orden de config.
func looks() -> Array[Look]:
	return _looks


## Avatar con ese id; null si no existe.
func find(id: String) -> Look:
	for look: Look in _looks:
		if look.id == id:
			return look
	return null


## Avatar con ese id, o el de siempre si no existe (guardados viejos o datos raros).
func look_or_default(id: String) -> Look:
	var look: Look = find(id)
	return look if look != null else find(_default_id)


## Id del avatar de siempre.
func default_id() -> String:
	return _default_id


static func _look_from(raw: Variant) -> Look:
	if not raw is Dictionary:
		return null
	var data: Dictionary = raw
	var look: Look = Look.new()
	look.id = str(data.get("id", ""))
	look.name_key = str(data.get("name_key", ""))
	look.female = bool(data.get("female", false))
	look.hair_style = str(data.get("hair_style", ""))
	if look.id.is_empty() or not HAIR_STYLES.has(look.hair_style):
		return null
	for field: String in ["skin", "hair", "jacket", "shirt", "pants"]:
		var text: String = str(data.get(field, ""))
		if not Color.html_is_valid(text):
			return null
		look.set(field, Color.html(text))
	return look
