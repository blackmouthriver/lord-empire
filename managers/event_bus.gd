extends Node
## Bus de eventos global. Los gestores emiten; las escenas escuchan y se redibujan.
##
## Regla: aquí solo se declaran señales. Nadie guarda estado en el bus.

## El dinero del jugador cambió. new_total es un BigNumber.
@warning_ignore("unused_signal")
signal money_changed(new_total: BigNumber)
## Se cargó o se creó una partida.
@warning_ignore("unused_signal")
signal game_loaded
