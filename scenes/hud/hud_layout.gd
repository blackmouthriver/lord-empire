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
## Barra de navegación de abajo: fila de vistas del mapa y fila de secciones.
const NAV_HEIGHT: float = 150.0
## Espacio entre una barra y un aviso que flota sobre el mapa.
const GAP: float = 12.0
## Fondo de las barras: opaco para que se note dónde termina el mapa.
const BAR_COLOR: Color = Color(0.09, 0.1, 0.14, 1.0)


## Alto de todo lo que está fijo arriba del mapa.
static func top_height() -> float:
	return TOP_BAR_HEIGHT + LEVEL_BAR_HEIGHT


## Alto de todo lo que está fijo abajo del mapa.
static func bottom_height() -> float:
	return NAV_HEIGHT + NEWS_HEIGHT


## Fondo opaco de una barra fija.
static func bar_style() -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = BAR_COLOR
	style.set_content_margin_all(6.0)
	return style
