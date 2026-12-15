extends Node
## Punto de acceso a los servicios de la plataforma (reloj, tienda, anuncios...).
##
## Cada servicio tiene una interfaz y dos versiones: la real y una falsa para el PC y las pruebas.
## Hasta la fase v4 solo existen las versiones falsas o de sistema.

var clock: GameClock = SystemClock.new()


## Reemplaza el reloj; lo usan las pruebas para controlar el tiempo.
func set_clock(new_clock: GameClock) -> void:
	clock = new_clock
