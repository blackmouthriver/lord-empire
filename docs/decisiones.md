# Decisiones

Todas las decisiones del proyecto, la más nueva arriba. Las de arquitectura tienen además su ADR.

| Fecha | Decisión | Detalle |
| --- | --- | --- |
| 15 dic 2026 | Pasajeros recurrentes: Aurelio (nivel 2: $150, $300, $800 + 3 lingotes) y Camila (nivel 4: $200, $400, $1.000 + 3 lingotes) en `data/story/passengers.json`; un viaje especial cada `[passengers.trips_between]` 6 viajes, paga × 1,5 y dura × 2; solo el jugador lo toma. Guardado versión 13. | Textos y nombres propuestos por Claude, sin confirmar. |
| 15 dic 2026 | Noticiero: cinta abajo de la pantalla con hasta `[news.max_queued]` 5 noticias en cola y 6 titulares de relleno; corre a 140 px/s. Textos de los titulares propuestos por Claude, sin confirmar | HU-27 |
| 15 dic 2026 | Retos diarios: 3 por día de calendario de 6 tipos en `[challenges]` (8-15 viajes $300; 2-4 con lluvia $400; 5-10 a tiempo $300; ganar $500-1.500 $250 + 1 lingote; 3-6 viajes de ventaja sobre Salgado $500 + 1 lingote; 10-30 viajes de conductores $400), elegidos con semilla del día; premios y meta de dinero +100 % por etapa. Guardado versión 12. Valores propuestos, sin confirmar | HU-26 |
| 15 dic 2026 | Recompensa diaria: racha de 7 días ($100, 150, 200, 300, 400, 600 y $1.000 + 5 lingotes) en `[daily_reward]`; el dinero crece +100 % por etapa (`stage_bonus` 1); el día cambia a la medianoche local; saltarse un día reinicia la racha; con el reloj atrasado no se entrega nada. Guardado versión 11. Valores propuestos, sin confirmar | HU-25 |
| 15 dic 2026 | Mapa vivo: un día de juego dura `[housing.day_minutes]` y empieza a las `[weather.start_hour]` 10:00; hora pico 7-9 y 17-19 multiplica × 2,5 el peso de las avenidas (columna 4 y fila 8 del barrio); llueve el 60 % de los días, de 2 a 4 horas, con 1 hora de aviso; con lluvia todas las calles pesan × 1,3 y los pedidos salen más seguido (× 0,7 del intervalo), pagan × 1,3 y dan × 1,3 de tiempo. El clima sale de la semilla y el tiempo de juego, no se guarda. Guardado versión 10. Valores propuestos, sin confirmar | HU-24 |
| 15 dic 2026 | Grupo Salgado (agresivo: decide cada 3 s, rinde 0,5, toma cualquier viaje; conservador: 6 s, 0,6, viajes de 6+ cuadras) en `[rival]`; taxis por etapa 1, 1, 2, 2, 3, 3; base en la intersección 53; solo toma pedidos con `[rival.min_order_age_s]` 8 s en el tablero; no existe offline; el marcador cuenta al jugador y sus conductores contra Salgado y se reinicia cada día de juego. Guardado versión 9. Valores propuestos, sin confirmar | HU-23 |
| 15 dic 2026 | Fase 2 en 4 sprints (HU-23 a HU-33); los sprints se encadenan y las pruebas manuales se hacen al final de cada fase; las sugerencias de jhonnatan quedan para el final de todas las fases | jhonnatan |
| 15 dic 2026 | Prólogo de 8 viñetas (`data/story/prologue.json`, textos PROLOGUE_1 a 8): Ciudad de México, el papá taxista, Grupo Salgado, cuarto alquilado con $50, jugar limpio, flotilla y "ser el Lord de la ciudad". Sale después del nombre y antes de la agencia; se vuelve a ver desde el perfil. Fondos de color de relleno hasta que haya arte (campo `image`). Las partidas viejas lo dan por visto. Guardado versión 8. Texto propuesto, sin confirmar | HU-09 |
| 15 dic 2026 | Vivienda: 6 viviendas en `[housing.homes]` con los nombres de las etapas (Cuarto $40/día solo alquiler; Apartamento pequeño $150/día o $12.000; Apartamento con vista $400/día o $35.000; Casa $900/día o $90.000; Penthouse $300.000 y Mansión $1.000.000 solo venta). Un día de juego = `[housing.day_minutes]` 10 min de juego activo; al mudarse se paga el primer día; con deuda de renta no se puede mudar; a una vivienda propia se muda gratis. Mejoras de la casa: Cama (+5 % experiencia por nivel) y Taller en casa (-10 % reparaciones, pide la cama). Autoload `Housing`. Guardado versión 7. Valores propuestos, sin confirmar | HU-21 |
| 15 dic 2026 | Mejoras del taxi propio: 4 ramas de 3 niveles en `[upgrades.taxi]` (Motor +10 % velocidad, Llantas -15 % desgaste, Ahorro -10 % consumo que pide Motor, Tanque +1,5 L que pide Ahorro); precio = base × nivel × `[economy.upgrade_cost_growth]` 1,15^(mejoras ya compradas). Nuevo autoload `Workshop` (Garage pasaba de 20 funciones públicas). Guardado versión 6. Valores propuestos, sin confirmar | HU-20 |
| 15 dic 2026 | Flotilla: hasta `[fleet.max_cars]` 5 carros además del taxi propio; el primero cuesta $2.500 y cada uno sube `[fleet.car_cost_growth]` 1,35 (2.500, 3.375, 4.556, 6.151, 8.304); un conductor por carro, cada uno con su salario. Guardado versión 5. Valores propuestos, sin confirmar | HU-22 |
| 15 dic 2026 | Taxi propio $2.000 y segundo carro $2.500; meta de primera contratación 25 a 40 min de juego activo; varios carros y conductores (HU-22) en el sprint 5; prólogo al sprint 6 | jhonnatan |
| 15 dic 2026 | Taxi propio $1.200 (igual al Compacto, sin renta); hace falta para comprar el segundo carro, que baja de $2.500 a $1.300 para que la primera contratación siga en la meta (minuto 20,5). Valores propuestos, sin confirmar | HU-19 |
| 15 dic 2026 | Agencia: 4 taxis (Compacto $30 de entrada y $10/min, Sedán $400 y $16/min, Familiar $1.200 y $24/min, Ejecutivo $3.000 y $35/min); renta por minuto de juego activo, deuda si no alcanza; cambiar de taxi lo entrega nuevo y lleno. Valores propuestos, sin confirmar | HU-18 |
| 15 dic 2026 | Al empezar se alquila un taxi de una gama de 4 y luego se compra el propio (sprint 4); mejoras del taxi y vivienda en el mapa con renta, mejoras y compra (sprint 5); prólogo pasa al sprint 5 | jhonnatan, HU-18 a HU-21 |
| 15 dic 2026 | Títulos en los niveles 1, 5, 15, 30, 50 y 80 (`career.stage_levels`) y un traje distinto por título; se quita `xp.second_look_level` | jhonnatan, HU-10 |
| 15 dic 2026 | Simulación de balance: estrategia fija del bot en `[balance_sim]` (2 sesiones de 15 min al día, rendimiento 0,7 como el modelo); el CI corre 1 día en las pruebas y 30 días en un paso aparte con resumen | HU-15 |
| 15 dic 2026 | Idioma: se guarda en `user://settings.json` (JSON, no ConfigFile, para no interpretar objetos desde `user://`); al cambiarlo se vuelve a cargar la escena principal | HU-14 |
| 15 dic 2026 | Conductor: toma pedidos del mismo tablero que el jugador con `DriverBrain` (ganancia neta por tiempo de manejo); rinde `[driver.efficiency]` descansando entre viajes; paga la gasolina de cada viaje; no cambia la reputación del jugador; un trabajo a medias se pierde al guardar | HU-11 |
| 15 dic 2026 | Guardado: el contenido se firma como texto dentro del JSON; dos respaldos rotan en cada guardado; un guardado cuyo dinero creció más de `[save.max_money_growth]` 1000 veces frente al anterior se descarta; el tiempo con el juego cerrado no cuenta para el viaje en curso | HU-13, ADR 0003 |
| 15 dic 2026 | Sprint 1 del MVP se adelanta; se empieza por HU-01 | Pedido de jhonnatan |
| 15 dic 2026 | Mapas como grafo en JSON (`data/maps/`); autoload `World` para datos fijos y `Config` para leer `balance.json` | HU-01 |
| 15 dic 2026 | Claude puede fusionar sus PR cuando el CI está en verde y avisa al hacerlo | ADR 0006 |
| 15 dic 2026 | main sin protección técnica (GitHub Free privado): regla del equipo, todo por PR | ADR 0006 |
| 15 dic 2026 | Orientación vertical, 720 × 1280 | ADR 0005 |
| 15 dic 2026 | Lista de pendientes del ciclo de vida aceptada | `docs/ciclo-de-vida.md` |
| 15 dic 2026 | Regla de pruebas: toda función pública de core/ tiene prueba (en vez de 80 % de cobertura) | ADR 0001 |
| 15 dic 2026 | Renderizador Compatibility por el Moto G22 | ADR 0001 |
| 15 dic 2026 | Repositorio privado `lord-empire` | — |
| 15 dic 2026 | Servidor futuro: Supabase (PostgreSQL) | ADR 0004 |
| 15 dic 2026 | Guardado local JSON + HMAC + respaldo | ADR 0003 |
| 15 dic 2026 | Arquitectura por capas con núcleo puro | ADR 0002 |
| 15 dic 2026 | Godot 4.8 + GDScript tipado | ADR 0001 |
| 14 dic 2026 | Nombre "Lord Empire: Taxi Tycoon"; lanzamiento Android dic 2027; CDMX primera ciudad | Diseño v4 |
