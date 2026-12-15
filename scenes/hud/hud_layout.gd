class_name HudLayout
extends RefCounted
## Medidas de las barras fijas de la pantalla (en píxeles de la vista de 720 de ancho). El mapa
## se ve entre la barra de arriba (dinero y nivel) y la de abajo (noticias y navegación); la
## cámara usa estas medidas para que ninguna barra tape el borde del mapa.

## Barra de dinero, reputación y gasolina.
const TOP_BAR_HEIGHT: float = 88.0
## Barra de nivel, experiencia y hora, debajo de la anterior.
const LEVEL_BAR_HEIGHT: float = 60.0
## Cinta de noticias, justo encima de la navegación.
const NEWS_HEIGHT: float = 56.0
## Barra de navegación de abajo: fila de la pestaña elegida y fila de pestañas con ícono.
const NAV_HEIGHT: float = 160.0
## Espacio entre una barra y un aviso que flota sobre el mapa.
const GAP: float = 12.0
## Píxeles que debe moverse el dedo para que una lista empiece a desplazarse. Sin esto, un
## temblor del dedo sobre un botón de una lista lo cancela y hay que tocar varias veces.
const SCROLL_DEADZONE: int = 24
## Fondo de las barras: opaco para que se note dónde termina el mapa.
const BAR_COLOR: Color = Color(0.09, 0.1, 0.14, 1.0)
## Texto de las barras: blanco con contorno oscuro para que se lea bien sobre la barra.
const TEXT_COLOR: Color = Color(1.0, 1.0, 1.0)
const OUTLINE_COLOR: Color = Color(0.0, 0.0, 0.0)
const OUTLINE_SIZE: int = 4


## Alto de todo lo que está fijo arriba del mapa.
static func top_height() -> float:
	return TOP_BAR_HEIGHT + LEVEL_BAR_HEIGHT


## Alto de todo lo que está fijo abajo del mapa.
static func bottom_height() -> float:
	return NAV_HEIGHT + NEWS_HEIGHT


## Pone la zona muerta de desplazamiento a todas las listas que hay bajo node.
static func apply_scroll_deadzone(node: Node) -> void:
	for scroll: Node in node.find_children("*", "ScrollContainer", true, false):
		(scroll as ScrollContainer).scroll_deadzone = SCROLL_DEADZONE


## Fondo opaco de una barra fija.
static func bar_style() -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = BAR_COLOR
	style.set_content_margin_all(6.0)
	return style


## Texto claro con contorno, para los rótulos de las barras fijas.
static func style_label(label: Label) -> void:
	label.add_theme_color_override("font_color", TEXT_COLOR)
	label.add_theme_color_override("font_outline_color", OUTLINE_COLOR)
	label.add_theme_constant_override("outline_size", OUTLINE_SIZE)
