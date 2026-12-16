class_name UiKit
extends RefCounted
## Piezas de interfaz armadas en código para los paneles nuevos (sprint 23): fondo del panel,
## textos y botones con el mismo estilo que el resto del HUD.

const BACKGROUND: Color = Color(0.08, 0.1, 0.16, 0.97)
const CORNER: int = 18
const BUTTON_HEIGHT: float = 64.0
const BUTTON_FONT: int = 24


## Fondo redondeado del panel con su margen.
static func panel_style(margin: int) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = BACKGROUND
	style.set_corner_radius_all(CORNER)
	style.set_content_margin_all(margin)
	return style


## Texto con ajuste de línea, alineado a la izquierda.
## Con width se fija el ancho mínimo: así un texto largo no hace el panel más alto de la cuenta.
static func left(text: String, font_size: int, color: Color, width: float = 160.0) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = width
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


## Texto centrado.
static func centered(text: String, font_size: int, color: Color, width: float = 160.0) -> Label:
	var label: Label = left(text, font_size, color, width)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


## Botón del alto estándar que llama a action.
static func button(text: String, action: Callable) -> Button:
	var node: Button = Button.new()
	node.text = text
	node.custom_minimum_size = Vector2(0.0, BUTTON_HEIGHT)
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	node.add_theme_font_size_override("font_size", BUTTON_FONT)
	node.pressed.connect(action)
	return node
