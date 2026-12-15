class_name StoryPanel
extends RefCounted
## Una viñeta de una historia (HU-09): su texto, su color de fondo y, cuando haya arte, su
## imagen.

## Clave del texto en i18n. Puede llevar {name} para el nombre del personaje.
var text_key: String = ""
var color: Color = Color.BLACK
## Ruta res:// de la imagen; vacía mientras el arte sea de relleno.
var image: String = ""


## Arma la viñeta desde data/; null si falta el texto o el color no es válido.
static func from_dict(data: Dictionary) -> StoryPanel:
	var key: Variant = data.get("text_key")
	var html: Variant = data.get("color")
	if not key is String or not html is String:
		return null
	var key_text: String = key
	var html_text: String = html
	if key_text.is_empty() or not Color.html_is_valid(html_text):
		return null
	var panel: StoryPanel = StoryPanel.new()
	panel.text_key = key_text
	panel.color = Color.html(html_text)
	var image_path: Variant = data.get("image", "")
	panel.image = image_path if image_path is String else ""
	return panel
