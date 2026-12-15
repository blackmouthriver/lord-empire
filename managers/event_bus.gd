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
## El taxi tiene una ruta nueva (puntos del mundo); vacía cuando ya no hay ruta.
@warning_ignore("unused_signal")
signal taxi_route_changed(points: PackedVector2Array)
## El taxi se movió. heading es la dirección unitaria del tramo.
@warning_ignore("unused_signal")
signal taxi_moved(world_position: Vector2, heading: Vector2)
## El taxi llegó a la intersección node_id.
@warning_ignore("unused_signal")
signal taxi_arrived(node_id: int)
## No hay camino posible hasta node_id.
@warning_ignore("unused_signal")
signal route_not_found(node_id: int)
## Apareció un pedido nuevo en el mapa.
@warning_ignore("unused_signal")
signal order_spawned(order: Order)
## Un pedido sin aceptar venció y salió del mapa.
@warning_ignore("unused_signal")
signal order_expired(order: Order)
