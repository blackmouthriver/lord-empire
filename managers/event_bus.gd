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
## El jugador tocó un pedido en el mapa (para abrir su detalle).
@warning_ignore("unused_signal")
signal order_tapped(order_id: int)
## Se aceptó un pedido; empieza el viaje.
@warning_ignore("unused_signal")
signal order_accepted(order: Order)
## Se rechazó un pedido.
@warning_ignore("unused_signal")
signal order_rejected(order: Order)
## El pasajero subió al taxi.
@warning_ignore("unused_signal")
signal trip_picked_up(trip: Trip)
## El pasajero llegó a su destino. on_time es false si se pasó del tiempo límite.
@warning_ignore("unused_signal")
signal trip_completed(trip: Trip, on_time: bool)
## La reputación cambió.
@warning_ignore("unused_signal")
signal reputation_changed(new_value: int)
## Se cobró un viaje: amount es un BigNumber; world_position es dónde quedó el taxi.
@warning_ignore("unused_signal")
signal trip_paid(amount: BigNumber, world_position: Vector2)
## Cambió la gasolina del tanque (litros).
@warning_ignore("unused_signal")
signal fuel_changed(liters: float)
## El taxi se quedó sin gasolina y se detuvo.
@warning_ignore("unused_signal")
signal taxi_out_of_fuel
## La grúa llevó el taxi a una gasolinera.
@warning_ignore("unused_signal")
signal taxi_towed(node_id: int)
## Un viaje en curso se perdió (por ejemplo, sin gasolina).
@warning_ignore("unused_signal")
signal trip_failed(trip: Trip)
## El jugador eligió el nombre de su personaje; empieza la partida.
@warning_ignore("unused_signal")
signal player_named(player_name: String)
## Pasó un tick fijo de la simulación (tick_seconds es su duración).
@warning_ignore("unused_signal")
signal sim_ticked(tick_seconds: float)
## Cambió la experiencia. progress es la fracción de la barra del nivel (0 a 1).
@warning_ignore("unused_signal")
signal xp_changed(level: int, progress: float)
## Subió de nivel. new_stage es true si además cambió de etapa (título, vivienda, carro).
@warning_ignore("unused_signal")
signal leveled_up(new_level: int, new_stage: bool)

## Se compró un carro para la flotilla; cars es cuántos hay ahora (desbloquea contratar).
@warning_ignore("unused_signal")
signal fleet_car_bought(cars: int)
## Se contrató un conductor. first_time es true la primera vez en la partida.
@warning_ignore("unused_signal")
signal driver_hired(first_time: bool)
## El conductor dejó de trabajar: fired true si lo despidió el jugador, false si renunció.
@warning_ignore("unused_signal")
signal driver_left(fired: bool)
## El conductor tomó un pedido del mapa.
@warning_ignore("unused_signal")
signal driver_took_order(order: Order)
## El taxi de un conductor de la flotilla se dañó (HU-53).
@warning_ignore("unused_signal")
signal fleet_taxi_broke(index: int)
## Se reparó o se le cambió una pieza al taxi del conductor index (HU-53).
@warning_ignore("unused_signal")
signal fleet_taxi_changed(index: int)
## El taxi del jugador pasó a manejarlo un conductor (true) o el jugador volvió al volante (HU-54).
signal chauffeur_changed(active: bool)
## Un conductor subió de nivel (HU-52) y ahora pide más salario.
@warning_ignore("unused_signal")
signal driver_promoted(driver_name: String, tier: int)
## El conductor entregó un pasajero y dejó amount (pago menos gasolina).
@warning_ignore("unused_signal")
signal driver_delivered(amount: BigNumber, world_position: Vector2)
## Primera vez que no alcanza el dinero para el salario del conductor.
@warning_ignore("unused_signal")
signal driver_unpaid
## El jugador cambió el idioma en Ajustes.
@warning_ignore("unused_signal")
signal language_changed(code: String)
## Se pagaron ganancias offline: net es lo que dejó el conductor menos su salario (puede ser
## negativo) y seconds el tiempo pagado.
@warning_ignore("unused_signal")
signal offline_earned(net: float, seconds: float, shops: float)
## Cambió el desgaste del taxi del jugador (0 a 1).
@warning_ignore("unused_signal")
signal wear_changed(wear: float)
## El taxi se averió a mitad de carrera: el viaje se pierde y hay que repararlo.
@warning_ignore("unused_signal")
signal taxi_broke_down
## Se reparó el taxi.
@warning_ignore("unused_signal")
signal taxi_repaired
## Se alquiló un taxi en la agencia (HU-18).
@warning_ignore("unused_signal")
signal car_rented(car_id: String)
## Se compró el taxi propio y se devolvió el alquilado (HU-19).
@warning_ignore("unused_signal")
signal own_taxi_bought
## Se compró un nivel de mejora del taxi propio (HU-20).
@warning_ignore("unused_signal")
signal taxi_upgraded(track_id: String, level: int)
## Cambió la vivienda donde vive (HU-21): al empezar, cargar, mudarse o comprar.
@warning_ignore("unused_signal")
signal home_changed(home_id: String)
## Se compró una vivienda.
@warning_ignore("unused_signal")
signal home_bought(home_id: String)
## Se compró un nivel de mejora de la vivienda.
@warning_ignore("unused_signal")
signal home_upgraded(track_id: String, level: int)
## Se terminó o se saltó el prólogo por primera vez (HU-09).
@warning_ignore("unused_signal")
signal prologue_seen
## Alguien recogió al pasajero de un pedido y lo quitó del tablero (HU-47). company es
## "player" (el jugador o su flotilla) o "rival"; contested si otra empresa también iba por él.
@warning_ignore("unused_signal")
signal order_taken(order: Order, company: String, contested: bool)
## El jugador llegó a recoger y otra empresa ya se había llevado al pasajero (HU-47).
@warning_ignore("unused_signal")
signal race_lost(order: Order)
## Un taxi rival va por un pedido del tablero (HU-23; desde HU-47 solo lo marca). company es
## el índice de la empresa rival (HU-55).
@warning_ignore("unused_signal")
signal rival_took_order(order: Order, company: int)
## Cambió el marcador del día entre la empresa del jugador y el rival.
@warning_ignore("unused_signal")
signal rival_score_changed(player_trips: int, rival_trips: int)
## Cambió cuántos taxis tiene el rival en la calle.
@warning_ignore("unused_signal")
signal rival_taxis_changed(count: int)
## Cambió la hora del día de juego (HU-24); hour va de 0 a 24.
@warning_ignore("unused_signal")
signal game_hour_changed(hour: float)
## Va a llover pronto (aviso antes del aguacero).
@warning_ignore("unused_signal")
signal rain_warning
## Empezó o paró la lluvia o la hora pico: las calles cambiaron de peso.
@warning_ignore("unused_signal")
signal weather_changed(raining: bool, rush: bool)
## Cambió la cantidad de lingotes (HU-25).
@warning_ignore("unused_signal")
signal gold_changed(total: int)
## El taxi del jugador cambió de pintura (HU-64). Solo es vista.
@warning_ignore("unused_signal")
signal paint_changed(id: String)
## Se reclamó la recompensa diaria del día day de la racha.
@warning_ignore("unused_signal")
signal daily_claimed(day: int)
## Cambió el avance o el cobro de los retos del día (HU-26).
@warning_ignore("unused_signal")
signal challenges_changed
## Se cumplió un reto del día (falta cobrarlo).
@warning_ignore("unused_signal")
signal challenge_completed(challenge: Challenge)
## Apareció el viaje especial de un pasajero recurrente (HU-28).
@warning_ignore("unused_signal")
signal passenger_waiting(order: Order)
## Se terminó el viaje especial step (desde 0) del pasajero id y dejó reward.
@warning_ignore("unused_signal")
signal passenger_trip_done(id: String, step: int, reward: Reward)

## Llegó un momento de un capítulo de la historia (HU-29): lost es el dinero que quitó la caída
## y reward el premio (puede estar vacío).
@warning_ignore("unused_signal")
signal chapter_beat_reached(chapter_index: int, beat_index: int, lost: float, reward: Reward)

## Empezó el duelo del capítulo (HU-30): order es el pedido VIP y seconds lo que tarda Salgado.
@warning_ignore("unused_signal")
signal duel_started(order: Order, seconds: float)

## El jugador recogió al VIP antes que Salgado.
@warning_ignore("unused_signal")
signal duel_picked_up

## Terminó el duelo: won dice si ganó; chapter_index es el capítulo que cerró.
@warning_ignore("unused_signal")
signal duel_finished(won: bool, chapter_index: int)

## Se compró el nivel level de la mejora de empresa track_id (HU-31).
@warning_ignore("unused_signal")
signal company_upgraded(track_id: String, level: int)

## La panadería cambió de estado (HU-32): state es un BakeryRules.State.
@warning_ignore("unused_signal")
signal bakery_changed(state: int)

## La panadería pagó amount al jugador; loan_done si con eso terminó de pagar el préstamo.
@warning_ignore("unused_signal")
signal bakery_paid(amount: float, loan_done: bool)

## Empezó la guerra de precios del capítulo 2 (HU-33); dura seconds de juego.
@warning_ignore("unused_signal")
signal price_war_started(seconds: float)
## Se pidió mostrar u ocultar los barrios pintados en el mapa (HU-34). Solo es vista.
@warning_ignore("unused_signal")
signal districts_view_toggled(visible: bool)
## Un taxi rival dejó a su pasajero en ese punto del mapa (HU-35); company es el índice de su
## empresa (HU-55).
@warning_ignore("unused_signal")
signal rival_delivered(world_position: Vector2, company: int)
## Un barrio cambió de dueño (HU-35): owner y previous son ZoneBoard.Owner.
@warning_ignore("unused_signal")
signal zone_owner_changed(district: int, owner: int, previous: int)
## Los barrios propios pagaron su ingreso pasivo (HU-35).
@warning_ignore("unused_signal")
signal zones_paid(amount: float)
## Se compró un negocio (HU-37).
@warning_ignore("unused_signal")
signal shop_bought(shop_id: String)
## La sede de la empresa subió a level (HU-49): 1 oficina, 2 edificio, 3 torre.
@warning_ignore("unused_signal")
signal hq_upgraded(level: int)
## El jugador tocó la sede de la empresa en el mapa (HU-49).
@warning_ignore("unused_signal")
signal hq_tapped
## El jugador tocó el edificio de un negocio en el mapa (HU-48); "bakery" es la panadería.
@warning_ignore("unused_signal")
signal shop_tapped(shop_id: String)
## Un negocio subió de nivel o cambió de precio (HU-37).
@warning_ignore("unused_signal")
signal shop_changed(shop_id: String)
## Los negocios pagaron su ingreso (HU-37).
@warning_ignore("unused_signal")
signal shops_paid(amount: float)
## Se pidió mostrar u ocultar las rutas de la flotilla y los rivales (HU-46). Solo es vista.
@warning_ignore("unused_signal")
signal routes_view_toggled(visible: bool)
## Se pidió mostrar u ocultar los negocios del mapa (capa Negocios de la pestaña Mapa).
@warning_ignore("unused_signal")
signal shops_view_toggled(visible: bool)
## Una empresa rival quedó vencida: lleva [rival.defeat_days] días sin barrios (HU-56).
@warning_ignore("unused_signal")
signal rival_defeated(company: int)
## El jugador compró la empresa rival company; cars son los carros que llegaron a su flotilla.
@warning_ignore("unused_signal")
signal rival_bought(company: int, cars: int)
## El jugador domina todos los barrios: ganó la ciudad (HU-56).
@warning_ignore("unused_signal")
signal city_won
## Terminó un día de juego para la pelea por la ciudad (HU-56); lo usa RivalShops (HU-61).
@warning_ignore("unused_signal")
signal city_day_ended
## Una empresa rival compró un negocio del mapa (HU-61).
@warning_ignore("unused_signal")
signal rival_bought_shop(shop_id: String, company: int)
## Al cerrar el día la vivienda subió (delta > 0) o bajó la reputación (HU-57).
@warning_ignore("unused_signal")
signal home_reputation(delta: int)
## Se compró, cambió o vendió la propiedad para arrendar id (HU-40).
@warning_ignore("unused_signal")
signal rental_changed(id: String)
## Un inquilino de la propiedad id pide una decisión (event es RentalProperty.Event).
@warning_ignore("unused_signal")
signal rental_event(id: String, event: int)
## Al cerrar el día entró (o salió, si es negativo) el neto de las propiedades.
@warning_ignore("unused_signal")
signal rentals_paid(net: float)
## Se tocó en el mapa la propiedad para arrendar id (HU-40).
@warning_ignore("unused_signal")
signal property_tapped(id: String)
## Se visitó a doña Rosa: empieza su bono de experiencia (HU-41).
@warning_ignore("unused_signal")
signal rosa_visited
## Llegó el rumor de una trampa de Salgado (HU-42); kind es RivalTrick.Kind.
@warning_ignore("unused_signal")
signal trick_rumor(kind: int)
## El jugador compró la defensa contra la trampa kind.
@warning_ignore("unused_signal")
signal trick_defended(kind: int)
## Cayó la trampa kind; defended dice si la defensa la paró.
@warning_ignore("unused_signal")
signal trick_landed(kind: int, defended: bool)
## Empezó el duelo del capítulo 3: retener al equipo durante duration_s segundos (HU-43).
@warning_ignore("unused_signal")
signal retention_started(duration_s: float)
## Salgado le ofrece más sueldo al conductor driver_name; hay unos segundos para igualarlo.
@warning_ignore("unused_signal")
signal retention_offer(driver_name: String)
## Empezó la licitación del aeropuerto, el duelo del capítulo 4 (HU-44).
@warning_ignore("unused_signal")
signal tender_started(duration_s: float)
## La alcaldía congeló (frozen) o liberó la sede en el capítulo 4 (HU-44).
@warning_ignore("unused_signal")
signal hq_frozen_changed(frozen: bool)
## Llegó el carro id al garaje de colección (HU-45).
@warning_ignore("unused_signal")
signal collection_car_added(id: String)
## Se completó la colección set_id y se pagó su premio (HU-45).
@warning_ignore("unused_signal")
signal collection_set_completed(set_id: String)
## El taxi del jugador llegó al origen: el pasajero espera a que lo recojan (HU-59).
@warning_ignore("unused_signal")
signal trip_at_pickup(trip: Trip)
## Se calificó el viaje del jugador: stars de 1 a 5 y la clave del comentario (HU-58).
@warning_ignore("unused_signal")
signal trip_rated(stars: int, comment_key: String)
## Empezó una noticia de la ciudad: tráfico, cierre, marcha o bolsa (HU-60).
@warning_ignore("unused_signal")
signal city_event_started(event: CityEvent)
## Cambió la Influencia (HU-62).
@warning_ignore("unused_signal")
signal influence_changed(total: int)
## Se vendió (sold) o delegó la ciudad y empieza una nueva; gained es la Influencia ganada.
@warning_ignore("unused_signal")
signal city_left(sold: bool, gained: int)
## Cambiaron los puntos o los premios cobrados del pase de temporada (HU-66).
@warning_ignore("unused_signal")
signal season_pass_changed
## Se cumplió un logro y se pagó su premio (HU-67).
@warning_ignore("unused_signal")
signal achievement_unlocked(id: String)
## Se abrió el cofre de la etapa stage con su premio (HU-67).
@warning_ignore("unused_signal")
signal stage_chest_opened(stage: int, reward: Reward)
## Cambió el avatar del jugador (HU-81).
@warning_ignore("unused_signal")
signal avatar_changed(id: String)

## Una empresa rival le quitó un negocio a otra (HU-77).
@warning_ignore("unused_signal")
signal rival_took_shop(shop_id: String, taker: int, victim: int)

## Un rival domina la ciudad y el jugador está en peligro de perderla (HU-78).
@warning_ignore("unused_signal")
signal player_in_danger(days_left: int)

## El jugador perdió la ciudad: pierde la sede y los barrios (HU-78).
@warning_ignore("unused_signal")
signal city_lost

## Se cerró un día de la ciudad y cambió la parte de cada empresa (HU-77).
@warning_ignore("unused_signal")
signal city_shares_changed

## Toca fundar la empresa del jugador: compró su primer taxi propio (HU-79).
@warning_ignore("unused_signal")
signal founding_ready

## Se fundó la empresa del jugador (HU-79).
@warning_ignore("unused_signal")
signal company_founded(company_name: String)
