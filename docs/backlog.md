# Backlog de Lord Empire: Taxi Tycoon

Fuente única de las historias de usuario. Cada historia tiene su issue en GitHub con la misma clave (HU-XX) y el milestone de su fase. Si una historia cambia, se cambia aquí primero y luego en la issue.

- **Formato:** Como [quién], quiero [qué], para [para qué]. Criterios en Dado / Cuando / Entonces.
- **Prioridad:** A imprescindible, B importante, C deseable.
- **Estimación:** horas de trabajo conjunto. Capacidad de un sprint de 2 semanas: unas 40 h.
- **Valores entre corchetes** (por ejemplo `[orders.spawn_interval_s]`) son parámetros de `config/balance.json`; los números al lado son el valor de partida.
- **Definición de listo (para empezar una HU):** criterios escritos, dependencias terminadas, valores de config propuestos, arte de relleno disponible.
- **Definición de terminado:** criterios cumplidos, pruebas unitarias en verde local y en CI, pruebas manuales PM-xx pasadas en el Moto G22, textos en es y en, PR revisado y fusionado, `docs/progreso.md` actualizado.

## Resumen

| Fase | Milestone | Historias | Horas estimadas |
| --- | --- | --- | --- |
| Fase 0: Fundación | Fase 0 | F0-01 a F0-06 | 22 |
| Fase 1: MVP | Fase 1 - MVP | HU-01 a HU-21 | 204 |
| Fase 2: Rival | Fase 2 - Rival | HU-23 a HU-33 (sprints 7 a 10) | 118 |
| Fase 3: Empresa | Fase 3 - Empresa | HU-34 a HU-57 (sprints 11 a 18) | 264 |
| Fase 4: Prestigio y monetización | Fase 4 - Monetizar | HU-62 a HU-81 (sprints 20 a 24 y lo de cuentas al final) | 216 |

---

## Fase 0: Fundación (15 dic 2026 a 3 ene 2027)

| Clave | Tarea | Resp. | Horas | Criterio de terminado |
| --- | --- | --- | --- | --- |
| F0-01 | Entorno Windows listo | jhonnatan | 6 | `.\tools\run_tests.ps1` da 16 pruebas en verde y el editor abre el proyecto |
| F0-02 | Despliegue al Moto G22 | jhonnatan + Claude | 4 | La pantalla inicial corre en el celular con despliegue en un clic |
| F0-03 | Tutorial "Tu primer juego 2D" y lecturas del plan | jhonnatan | 6 | Tutorial terminado; dudas anotadas en una issue |
| F0-04 | Ejercicio guiado: taxi en cuadrícula 5 × 5 | jhonnatan + Claude | 4 | El taxi va a la intersección tocada; queda en una rama de práctica |
| F0-05 | Logger común (`managers/log.gd`) | Claude | 2 | Niveles debug/info/warn/error; en exportación solo warn y error; pruebas |
| F0-06 | Mapa de pantallas del MVP y guía de UI | Claude + jhonnatan | — (incluido) | `docs/ui.md` con flujo de pantallas, tamaños mínimos y zonas seguras, aprobado |

---

## Fase 1: MVP (4 ene a 28 feb 2027)

Puerta de la fase: jhonnatan y al menos tres personas juegan 15 minutos y dicen que quieren seguir; contratar al primer conductor se siente como un premio.

### HU-01 Ver la ciudad · A · 12 h · Sprint 1

Como jugador, quiero ver el barrio y moverme por él, para ubicar pedidos y mi taxi.

Depende de: F0-02.

1. **Dado** que abro el juego, **cuando** termina de cargar, **entonces** veo un barrio en cuadrícula con calles, edificios y mi taxi en una intersección.
2. **Dado** que veo el mapa, **cuando** arrastro un dedo, **entonces** la cámara se mueve con el dedo y nunca muestra fuera de los límites del mapa.
3. **Dado** que veo el mapa, **cuando** pellizco, **entonces** el zoom cambia entre `[camera.zoom_min]` 0.5 y `[camera.zoom_max]` 2.0 y no pasa de esos límites.
4. **Dado** un Moto G22, **cuando** abro el juego en frío, **entonces** la ciudad aparece en menos de 3 s y se mantiene en 60 cuadros por segundo al mover la cámara.
5. **Dado** el grafo del barrio en `data/`, **cuando** se carga, **entonces** cada intersección del grafo coincide con una intersección dibujada.

Pruebas: carga del grafo desde datos (nodos, aristas, sentido); límites de cámara como función pura. Manual: PM-03.

### HU-02 Recibir pedidos · A · 10 h · Sprint 1

Como taxista, quiero que aparezcan pedidos de viaje, para tener trabajo.

Depende de: HU-01, HU-04 (grafo).

1. **Dado** que estoy en la ciudad, **cuando** pasan `[orders.spawn_interval_s]` 8 s, **entonces** aparece un pedido con origen, destino, pago estimado y tiempo límite.
2. **Dado** que hay `[orders.max_visible]` 4 pedidos visibles, **cuando** toca crear otro, **entonces** no se crea.
3. **Dado** un pedido sin aceptar, **cuando** vence su tiempo `[orders.expire_s]` 30 s, **entonces** desaparece del mapa.
4. **Dado** un pedido nuevo, **entonces** su origen y su destino son intersecciones distintas y existe ruta entre ellas.
5. **Dado** un pedido, **entonces** su pago estimado se calcula con la distancia de la ruta por `[orders.pay_per_unit]` más `[orders.base_pay]`.

Pruebas: generador con semilla fija; tope de pedidos; vencimiento con FakeClock; origen y destino conectados. Manual: parte de PM-04.

### HU-03 Aceptar o rechazar · A · 8 h · Sprint 2

Como taxista, quiero decidir si tomo un pedido, para elegir los que más me convienen.

Depende de: HU-02.

1. **Dado** un pedido visible, **cuando** lo toco, **entonces** veo su detalle (origen, destino, pago, tiempo, distancia) con botones Aceptar y Rechazar.
2. **Dado** que mi taxi está libre, **cuando** acepto, **entonces** el taxi va al origen y el pedido queda "en curso".
3. **Dado** que mi taxi tiene un pedido en curso, **cuando** toco otro pedido, **entonces** el botón Aceptar está deshabilitado y se explica por qué.
4. **Dado** un pedido, **cuando** lo rechazo, **entonces** desaparece y la reputación baja `[reputation.reject_penalty]` 1 punto, sin bajar de 0.
5. **Dado** que mi gasolina no alcanza para ir al origen y luego al destino, **cuando** abro el detalle, **entonces** veo una advertencia antes de aceptar.
6. **Dado** varios pedidos, **entonces** se guardan en un heap (OrderQueue) que devuelve primero el de mayor prioridad.

Pruebas: OrderQueue (insertar, sacar, orden, vacío); reglas de aceptación; reputación con límites. Manual: PM-05.

### HU-04 Ruta más corta · A · 16 h · Sprint 1

Como taxista, quiero que el taxi siga la ruta más corta, para llegar a tiempo.

Depende de: HU-01.

1. **Dado** un origen y un destino, **cuando** se calcula la ruta, **entonces** se usa Dijkstra implementado a mano en `core/` sobre el grafo ponderado.
2. **Dado** una calle de un solo sentido, **entonces** la ruta nunca la recorre en contra.
3. **Dado** que no hay camino posible, **entonces** la ruta devuelve "sin ruta" y el pedido no se puede aceptar.
4. **Dado** una ruta calculada, **cuando** el taxi viaja, **entonces** se mueve de forma fluida por las calles y la ruta se ve dibujada en el mapa.
5. **Dado** que sube el peso de una calle, **cuando** se recalcula, **entonces** la ruta cambia si hay otra más barata.

Pruebas: ruta conocida en grafo pequeño; sentido único; sin ruta; cambio de peso; comparación contra fuerza bruta en 200 grafos al azar con semilla. Manual: PM-04.

### HU-05 Cobrar y ganar reputación · A · 6 h · Sprint 2

Como taxista, quiero cobrar al llegar, para ganar dinero.

Depende de: HU-03, HU-04.

1. **Dado** un viaje en curso, **cuando** dejo al pasajero dentro del tiempo, **entonces** recibo el pago completo y la reputación sube `[reputation.on_time_bonus]` 1 punto, sin pasar de 100.
2. **Dado** un viaje en curso, **cuando** llego tarde, **entonces** recibo `[orders.late_pay_ratio]` 50 % del pago y la reputación baja 1 punto.
3. **Dado** un cobro, **entonces** veo una animación del dinero que sube y el saldo nuevo en formato corto (1.5K).
4. **Dado** cualquier cobro, **entonces** el dinero se suma a través de GameState y el EventBus avisa el cambio.

Pruebas: pago a tiempo y tarde; límites de reputación 0 a 100. Manual: PM-04, PM-05.

### HU-06 Gasolina · A · 10 h · Sprint 2

Como taxista, quiero manejar mi gasolina, para no quedarme varado.

Depende de: HU-04, HU-05.

1. **Dado** un viaje, **cuando** el taxi avanza, **entonces** gasta gasolina proporcional a la distancia (`[fuel.per_unit]`).
2. **Dado** una gasolinera del mapa, **cuando** llevo el taxi y pago, **entonces** el tanque se llena y se cobra lo que falte por `[fuel.price_per_liter]`.
3. **Dado** que no me alcanza el dinero para la compra, **entonces** el botón de compra está deshabilitado y el dinero nunca queda negativo.
4. **Dado** que la gasolina llega a 0, **entonces** el taxi se detiene, el viaje en curso se pierde y se ofrece la grúa por `[fuel.tow_cost]`.
5. **Dado** que no tengo dinero ni para la grúa, **entonces** la grúa es gratis una vez cada `[fuel.free_tow_cooldown_h]` 24 h, para que nadie quede bloqueado.

Pruebas: consumo proporcional; compra sin dinero; dinero nunca negativo; grúa gratis con FakeClock. Manual: PM-06.

### HU-07 Desgaste y reparación · B · 6 h · Sprint 4

Como taxista, quiero cuidar mi carro, para que no falle.

Depende de: HU-05.

1. **Dado** un viaje terminado, **entonces** el desgaste sube `[wear.per_trip]` y se ve en el perfil del carro.
2. **Dado** un desgaste mayor a `[wear.risk_threshold]` 70 %, **cuando** empieza un viaje, **entonces** hay probabilidad `[wear.breakdown_chance]` de falla a mitad de carrera.
3. **Dado** el panel "Mi taxi" (el mecánico llega donde esté), **cuando** pago la reparación (`[wear.repair_cost]` con el desgaste al máximo, proporcional al desgaste), **entonces** el desgaste vuelve a 0.
5. **Dado** el taxi averiado y sin dinero para repararlo, **entonces** hay una reparación de emergencia gratis que lo deja en el umbral, para no quedar atrapado.
4. **Dado** desgaste mayor al umbral, **entonces** se muestra un aviso antes de aceptar pedidos.

Pruebas: subida del desgaste; reparación; probabilidad de falla con semilla fija (1.000 tiradas dentro del margen esperado).

### HU-08 Nombre del personaje · A · 4 h · Sprint 2

Como jugador, quiero ponerle nombre a mi personaje o dejar el sugerido, para sentirlo mío.

1. **Dado** una partida nueva, **cuando** llego a la pantalla de nombre, **entonces** veo "Mateo Rivas" escrito y editable.
2. **Dado** un nombre, **entonces** se aceptan letras (con tildes y ñ), espacios, guion y apóstrofo, entre 2 y 20 caracteres, sin contar espacios al inicio y al final.
3. **Dado** un nombre inválido, **entonces** el botón Continuar está deshabilitado y se muestra el motivo.
4. **Dado** un nombre aceptado, **entonces** aparece en el perfil y en los diálogos de la historia.

Pruebas: vacío, 1 carácter, 21 caracteres, tildes, ñ, solo espacios, números, emojis. Manual: PM-01, PM-02.

### HU-09 Prólogo · B · 10 h · Sprint 6 · Hecha (PR 80, 81)

Como jugador, quiero conocer la historia de mi personaje, para engancharme.

Depende de: HU-08, HU-14.

1. **Dado** la primera partida, **cuando** empieza, **entonces** se muestra el prólogo en viñetas con texto (máximo 8 viñetas).
2. **Dado** el prólogo, **cuando** toco la pantalla, **entonces** avanza a la siguiente viñeta; con el botón Saltar termina.
3. **Dado** que ya vi el prólogo, **cuando** abro el menú Historia, **entonces** lo puedo volver a ver.
4. **Dado** el prólogo, **entonces** sus textos vienen de `i18n/` y de `data/`, no del código.

Pruebas: secuencia de viñetas desde datos; marca de "visto" guardada. Manual: PM-01.

### HU-10 Evolución del personaje · A · 12 h · Sprint 3

Como jugador, quiero ver cómo mi personaje progresa, para sentir que salgo adelante.

1. **Dado** un viaje terminado, **entonces** gano experiencia `[xp.per_trip]` y la barra de nivel avanza.
2. **Dado** que la experiencia llega al umbral del nivel (`[xp.level_curve]`), **entonces** subo de nivel y se ve una animación de celebración.
3. **Dado** mi nivel, **entonces** el título corresponde a la tabla de `config/` (por ejemplo nivel 1 "Taxista novato", nivel 5 "Taxista de confianza").
4. **Dado** el perfil, **entonces** muestra nombre, nivel, título, vivienda actual y carro.
5. **Dado** que alcanzo el nivel de una nueva etapa (`[career.stage_levels]`), **entonces** el personaje cambia de ropa: un traje por título (decidido por jhonnatan el 15 dic).

Pruebas: umbrales de nivel; experiencia que sobra pasa al siguiente nivel; título por nivel; varios niveles de una vez.

### HU-11 Primer conductor · A · 16 h · Sprint 3

Como dueño, quiero contratar un conductor, para ganar dinero sin manejar.

Depende de: HU-05, HU-06, HU-13.

1. **Dado** que tengo `[fleet.second_car_cost]` en dinero, **cuando** compro el segundo carro, **entonces** se desbloquea la contratación.
2. **Dado** el segundo carro, **cuando** contrato un conductor, **entonces** toma pedidos solo con la misma lógica de decisión que usará la IA (pago, distancia, gasolina).
3. **Dado** un conductor contratado, **entonces** cobra `[driver.salary_per_hour]` por hora de juego, descontado automáticamente.
4. **Dado** que no alcanza el dinero para el salario, **entonces** el conductor avisa una vez y renuncia si sigue sin pago después de `[driver.grace_hours]` 1 h de juego.
5. **Dado** un conductor, **cuando** lo despido, **entonces** deja de trabajar y de cobrar.
6. **Dado** la primera contratación, **entonces** hay una pequeña celebración (la puerta del MVP pide que se sienta como premio).

Pruebas: decisión del conductor con casos fijos; salario; renuncia; despido. Manual: PM-07.

### HU-12 Ganancias offline · A · 10 h · Sprint 4

Como jugador, quiero ganar mientras no juego, para volver con gusto.

Depende de: HU-11, HU-13, HU-16.

1. **Dado** que cerré el juego con un conductor contratado, **cuando** vuelvo, **entonces** veo una ventana con lo que ganó mientras no estaba (ingresos menos salarios).
2. **Dado** el tiempo fuera, **entonces** se pagan como máximo `[economy.offline_max_hours]` 2 h.
3. **Dado** que la hora del celular retrocedió desde el último guardado, **entonces** no se paga nada de ese periodo y se registra un aviso en el log.
4. **Dado** el cálculo offline, **entonces** usa la misma simulación que el juego activo (sim/), en pasos grandes, y da el mismo resultado que jugar ese tiempo con un margen de 5 %.

Pruebas: tope de horas; hora que retrocede; comparación activo contra offline. Manual: PM-07, PM-08, PM-09.

### HU-13 Guardar y cargar · A · 14 h · Sprint 3

Como jugador, quiero que mi progreso se guarde, para no perderlo.

1. **Dado** que estoy jugando, **entonces** la partida se guarda cada `[save.autosave_s]` 30 s, al ir a segundo plano y al salir.
2. **Dado** una partida guardada, **cuando** abro el juego, **entonces** se carga en el mismo estado (dinero, carros, conductor, nivel, nombre, viaje en curso).
3. **Dado** un archivo dañado o con firma inválida, **entonces** se usa la copia de respaldo anterior y se avisa al jugador.
4. **Dado** que ninguna copia sirve, **entonces** se ofrece empezar de nuevo sin cerrar el juego.
5. **Dado** el guardado, **entonces** se escribe primero en un archivo temporal y luego se renombra; incluye `save_version` y pasa por migraciones.

Pruebas: ida y vuelta del estado; archivo alterado; archivo cortado a la mitad; migración de versión 1 a 2 con un archivo de referencia. Manual: PM-10.

### HU-14 Idiomas · B · 6 h · Sprint 3

Como jugador, quiero jugar en español o inglés.

1. **Dado** un celular en español, **entonces** el juego abre en español; en inglés, en inglés; en otro idioma, en inglés.
2. **Dado** Ajustes, **cuando** cambio el idioma, **entonces** todo el texto visible cambia sin reiniciar.
3. **Dado** el código, **entonces** ningún texto visible está escrito en scenes/ ni en core/ (lo revisa una prueba).
4. **Dado** los números, **entonces** el formato corto (K, M) es igual en ambos idiomas.

Pruebas: selección de idioma; búsqueda de textos sueltos en escenas. Manual: PM-11.

### HU-15 Simulación de balance · A · 8 h · Sprint 3 (técnica)

Depende de: HU-16.

Como equipo, queremos simular 30 días de partida en segundos, para detectar una economía rota antes de que la vea un jugador.

1. **Dado** `config/balance.json`, **cuando** corro la simulación, **entonces** un bot juega 30 días con una estrategia fija y semilla fija.
2. **Dado** el resultado, **entonces** se genera un resumen: dinero por día, día de la primera contratación, dinero máximo.
3. **Dado** un cambio en config/, **entonces** el CI corre la simulación y falla si la primera contratación cae fuera de `[balance_targets.first_hire_minutes]` 25 a 40 minutos de juego activo (antes 10 a 25; cambiado el 15 dic al subir los precios).

### HU-16 Simulación por ticks · A · 8 h · Sprint 2 (técnica)

Como equipo, queremos que la economía avance en pasos fijos, para que el juego activo y el offline den el mismo resultado.

1. **Dado** el juego corriendo, **entonces** la economía avanza `[sim.ticks_per_second]` 10 veces por segundo, sin importar los cuadros por segundo.
2. **Dado** un intervalo largo, **cuando** se simula en pasos grandes, **entonces** el resultado difiere menos de 5 % del cálculo paso a paso.

### HU-18 Alquilar el primer taxi · A · 10 h · Sprint 4

Como taxista que empieza sin nada, quiero alquilar un taxi eligiéndolo de una gama, para arrancar a trabajar y soñar con los mejores.

Depende de: HU-05, HU-06, HU-13. Idea de jhonnatan (15 dic).

1. **Dado** una partida nueva, **después** del nombre, **entonces** veo la agencia de alquiler con `[rental.cars]` (4 taxis) ordenados del más barato al más caro, con velocidad, tanque, consumo y costo de alquiler.
2. **Dado** mi presupuesto inicial `[economy.start_money]`, **entonces** solo puedo alquilar el más barato; los demás se ven con candado y el dinero que falta.
3. **Dado** un taxi alquilado, **entonces** pago `[rental.cars[i].rent_per_hour]` por hora de juego activo, descontado solo, y sus datos (velocidad, tanque, consumo, desgaste) se usan al manejar.
4. **Dado** un taxi alquilado, **entonces** tiene desgaste y reparación como en HU-07 (los pago yo, no la agencia).
5. **Dado** que no alcanza para el alquiler, **entonces** se acumula como deuda y no se puede cambiar de taxi hasta pagarla.
6. **Dado** la partida guardada, **entonces** se conserva qué taxi alquilé y su desgaste (migración del guardado a la versión 3).

Pruebas: orden de la gama; candado por presupuesto; cobro por hora; datos del carro aplicados; migración v2 a v3. Manual: PM-14 (nueva).

### HU-19 Comprar el taxi propio · A · 8 h · Sprint 4

Como taxista, quiero comprar mi propio taxi y devolver el alquilado, para dejar de pagar renta y empezar a crecer.

Depende de: HU-18, HU-07.

1. **Dado** que tengo `[own_taxi.cost]`, **cuando** compro mi taxi, **entonces** devuelvo el alquilado, se deja de cobrar la renta y hay una pequeña celebración.
2. **Dado** el taxi propio, **entonces** es muy parecido al alquilado más barato y tiene desgaste y reparación (HU-07).
3. **Dado** el taxi propio, **entonces** queda listo para su árbol de mejoras (HU-20, sprint 5).
4. **Dado** que no tengo taxi propio, **entonces** no puedo comprar el segundo carro ni contratar (HU-11).
5. **Dado** el cambio, **entonces** la simulación de balance (HU-15) se ajusta y la primera contratación cae entre 25 y 40 minutos de juego activo.

Pruebas: compra con y sin dinero; fin de la renta; orden de desbloqueo; meta de balance. Manual: PM-15 (nueva).

### HU-17 Pausa y ciclo de vida de la app · A · 4 h · Sprint 4

Como jugador, quiero que el juego se pause bien, para no perder nada al recibir una llamada.

1. **Dado** que el juego pasa a segundo plano (llamada, bloqueo, cambio de app), **entonces** se pausa y se guarda.
2. **Dado** que vuelvo, **entonces** se calculan las ganancias offline si pasó más de `[economy.offline_min_seconds]` 60 s.
3. **Dado** que giro el celular, **entonces** el juego sigue en vertical.

Manual: PM-12, PM-13.

### Plan de sprints del MVP

| Sprint | Fechas (2027) | Historias | Horas |
| --- | --- | --- | --- |
| 1 | 4 a 17 ene | HU-01, HU-04, HU-02 | 38 |
| 2 | 18 a 31 ene | HU-03, HU-05, HU-06, HU-08, HU-16 | 36 |
| 3 | 1 a 14 feb | HU-10, HU-11, HU-13, HU-14, HU-15 | 56 |
| 4 | 15 a 28 feb | HU-07, HU-12, HU-17, HU-18, HU-19, ropa por título | 40 |
| 5 | 1 a 14 mar | HU-22, HU-20, HU-21, pulido | 40 |
| 6 | 15 a 28 mar | HU-09, pulido y puerta | — |

El 15 dic jhonnatan también decidió subir los precios (taxi propio $2.000, segundo carro $2.500), poder tener varios carros y conductores (HU-22) en el sprint 5 y pasar el prólogo al sprint 6. Antes había decidido meter el taxi alquilado y el propio (HU-18, HU-19) en el sprint 4 y las mejoras y la vivienda (HU-20, HU-21) en el sprint 5. Esto adelanta parte de E2-3 y E3-3.

El sprint 3 está cargado: si al final del sprint 2 la velocidad real es menor a 35 h, HU-14 pasa al sprint 4 y HU-07 y HU-09 quedan como candidatas a recorte.

---

## Fases siguientes (épicas por refinar)

Cada épica se divide en historias con criterios completos un mes antes de su fase.

### Sprint 5 (por refinar al cerrar el sprint 4)

#### HU-22 Flotilla: varios carros y conductores · A · 14 h · Sprint 5 · Hecha (PR 76)

Como dueño, quiero comprar varios carros y contratar varios conductores, para que mi empresa crezca. Pedido por jhonnatan el 15 dic (adelanta parte de E3-2).

1. **Dado** el taxi propio, **cuando** compro carros para conductores, **entonces** cada carro cuesta `[fleet.second_car_cost]` el primero y sube `[fleet.car_cost_growth]` cada uno, hasta `[fleet.max_cars]`.
2. **Dado** un carro sin conductor, **cuando** contrato, **entonces** el conductor trabaja solo con la misma lógica que el primero y cobra su salario.
3. **Dado** varios conductores, **entonces** el panel de flotilla los lista con su estado y se puede despedir a cada uno.
4. **Dado** que no alcanza para los salarios, **entonces** avisan y renuncian como en HU-11, uno por uno.
5. **Dado** la partida guardada, **entonces** se conservan todos los carros y conductores (migración del guardado).
6. **Dado** las ganancias offline, **entonces** cuentan a todos los conductores.

#### HU-20 Mejoras del taxi propio · A · 12 h · Sprint 5 · Hecha (PR 77)

Como taxista, quiero mejorar mi taxi en un árbol de mejoras, para ganar más y cuidar menos.

1. **Dado** el taxi propio, **entonces** veo un árbol `[upgrades.taxi]` (por ejemplo motor, tanque, llantas, suspensión) donde cada mejora pide la anterior.
2. **Dado** una mejora comprada, **entonces** cambia su dato (velocidad, litros, consumo o desgaste) y se ve en el carro.
3. **Dado** el costo, **entonces** sube con `[economy.upgrade_cost_growth]`.

#### HU-21 Vivienda en el mapa · A · 14 h · Sprint 5 · Hecha (PR 78)

Como personaje, quiero ver dónde vivo, pagar mi renta y mudarme a algo mejor, para sentir que salgo adelante.

1. **Dado** la partida, **entonces** mi vivienda se ve en el mapa con un ícono.
2. **Dado** una vivienda alquilada, **entonces** pago `[housing.rent_per_day]` cada día de juego.
3. **Dado** el mapa, **entonces** hay lugares para alquilar y, con más dinero, para comprar; al comprar deja de cobrarse la renta.
4. **Dado** mi vivienda, **entonces** puedo comprarle mejoras que dan bonos pequeños (por ejemplo, descanso que da más experiencia).
5. **Dado** el perfil, **entonces** la vivienda que se muestra es la real y no solo el texto de la etapa.

### Fase 2: Rival

Refinada el 15 dic 2026 a pedido de jhonnatan, que prefiere seguir con la implementación y dejar sus sugerencias para el final de todas las fases. Las épicas E2-1 a E2-5 quedan en 11 historias y 4 sprints.

| Sprint | Historias | Horas |
| --- | --- | --- |
| 7 | HU-23 Grupo Salgado en la calle, HU-24 Lluvia y hora pico | 28 |
| 8 | HU-25 Recompensa diaria, HU-26 Retos diarios, HU-27 Noticiero | 26 |
| 9 | HU-28 Pasajeros recurrentes, HU-29 Capítulo 1, HU-30 Duelo del capítulo 1 | 32 |
| 10 | HU-31 Mejoras de la empresa, HU-32 Capítulo 2, HU-33 Duelo del capítulo 2 | 32 |

#### HU-23 Grupo Salgado en la calle · A · 14 h · Sprint 7 · Hecha (PR 94)

Como jugador quiero ver los taxis de Grupo Salgado peleándome los mismos pedidos, para sentir que tengo un rival y apurarme.

1. Después del prólogo aparecen taxis de Grupo Salgado en el mapa, con un color propio. La cantidad depende de la etapa del jugador (`[rival.taxis_by_stage]`).
2. Los taxis del rival deciden con la misma regla que los conductores (`DriverAgent` y `DriverBrain`), con una personalidad: agresivo (decide rápido, toma cualquier viaje) o conservador (solo viajes largos). Salgado en Ciudad de México es agresivo.
3. Juego limpio para el jugador: el rival solo mira pedidos con al menos `[rival.min_order_age_s]` segundos en el tablero, así el jugador siempre los ve primero.
4. Cuando el rival se lleva un pedido, desaparece del tablero y sale un aviso corto.
5. Un panel "Rival" muestra los viajes de hoy de Rivas y de Salgado.
6. Con el juego cerrado el rival no existe: las ganancias offline no cambian.
7. La simulación de balance incluye al rival y la primera contratación sigue entre 25 y 40 minutos.
8. Se guardan los viajes del día de cada empresa; las posiciones del rival no (vuelve a su base al cargar).

Manual: ver los taxis del rival, ver que se llevan un pedido con aviso y revisar el panel.

#### HU-24 Lluvia y hora pico · A · 14 h · Sprint 7 · Hecha (PR 95)

Como jugador quiero que la ciudad cambie con la lluvia y la hora pico, para tener que adaptar mis rutas y aprovechar los mejores momentos.

1. El día de juego (`[housing.day_minutes]`) tiene una hora visible en el HUD y franjas de hora pico (`[weather.rush_hours]`).
2. Llueve en episodios elegidos con semilla (`[weather.rain_*]`); el HUD avisa antes de que empiece.
3. El peso de cada calle es distancia × f_tráfico × f_clima: con lluvia o en hora pico el taxi va más lento y las rutas se calculan con los pesos nuevos.
4. Con lluvia salen más pedidos y pagan más (`[weather.rain_spawn_factor]`, `[weather.rain_pay_factor]`).
5. Lluvia con partículas de CPU (renderizador Compatibility) y un tono más oscuro; ícono de clima en el HUD.
6. Conductores y rival usan los mismos pesos.
7. El clima no se guarda: se calcula del día y la semilla, así no se puede forzar la lluvia cambiando el guardado.

Manual: ver la lluvia, el aviso, el taxi más lento y los pedidos que pagan más; mirar que no se trabe en el celular.

#### HU-25 Recompensa diaria con racha · A · 8 h · Sprint 8 · Hecha (PR 96)

Una recompensa al abrir el juego cada día, con racha de 7 días; el día 7 da lingotes (segunda moneda, que por ahora solo se gana). Si el reloj del celular retrocede no se entrega nada. Valores en `[daily_reward]`.

#### HU-26 Retos diarios · A · 10 h · Sprint 8 · Hecha (PR 97)

Tres retos al día elegidos con semilla de la fecha (por ejemplo: 10 viajes con lluvia, gánale 5 pedidos a Salgado, 3 viajes a tiempo seguidos), con progreso visible y premio en dinero o lingotes.

#### HU-27 Noticiero de la ciudad · B · 8 h · Sprint 8 · Hecha (PR 98)

Cinta de titulares abajo de la pantalla: lluvia que viene, hora pico, rumores de Salgado y logros del jugador. Textos en `i18n/textos.csv`.

#### HU-28 Pasajeros recurrentes · A · 12 h · Sprint 9 · Hecha (PR 99)

Don Aurelio y Camila aparecen como pedidos con estrella; cada uno tiene 3 viajes especiales con diálogo y una recompensa al terminar su historia.

#### HU-29 Capítulo 1 "El taxi alquilado" · A · 10 h · Sprint 9 · Hecha (PR 100)

Escenas del capítulo 1 con su caída (le roban el taxi en una carrera) y cómo se levanta (un cliente agradecido lo ayuda). La caída nunca quita más de una parte de lo que tiene el jugador.

#### HU-30 Duelo del capítulo 1 · A · 10 h · Sprint 9 · Hecha (PR 101)

Carrera por el pasajero VIP: llevarlo antes que el taxi de Salgado, con tiempo límite y recompensa grande.

#### HU-31 Mejoras de la empresa · A · 12 h · Sprint 10 · Hecha (PR 102)

Árbol de mejoras de la empresa con requisito padre (despacho más rápido, conductores más rápidos, salarios más bajos), con el mismo `UpgradeTree` del taxi.

#### HU-32 Capítulo 2 "Mi propio carro" · B · 12 h · Sprint 10 · Hecha (PR 103)

Escenas del capítulo 2: la panadería con la hermana (primer negocio simple), el incendio y el seguro o el préstamo.

#### HU-33 Duelo del capítulo 2 · B · 10 h · Sprint 10 · Hecha (PR 104)

Guerra de precios en tu barrio contra Salgado durante un fin de semana de juego.

### Fase 3: Empresa (mayo a julio)

Refinada el 15 dic 2026, con la fase 2 terminada y sus pruebas manuales pasadas. Las épicas E3-1 a E3-5 quedan en 12 historias y 4 sprints. El mismo día jhonnatan mandó 17 mejoras para volverlo un juego de economía y estrategia (lucha económica y hegemónica) y decidió meterlas en esta fase: épicas E3-6 a E3-9, historias HU-46 a HU-57, sprints 13 a 16. Los sprints 13 y 14 originales pasan a ser el 17 y el 18. El arte final en caricatura (E3-5) lo hace jhonnatan aparte; el código deja los lugares listos para cambiar las imágenes.

| Épica | Historias |
| --- | --- |
| E3-1 Ciudad completa | HU-34, HU-35 |
| E3-2 Flotilla | HU-36 |
| E3-3 Negocios y propiedades | HU-37, HU-38, HU-39, HU-40 |
| E3-4 Familia y trampas | HU-41, HU-42 |
| E3-5 Historia y arte | HU-43, HU-44, HU-45 |
| E3-6 Mapa estratégico | HU-46, HU-47, HU-48 |
| E3-7 Sede y negocios gestionables | HU-49, HU-50, HU-51 |
| E3-8 Flotilla de verdad | HU-52, HU-53, HU-54 |
| E3-9 Hegemonía | HU-55, HU-56, HU-61, HU-57 |
| E3-10 Servicio y ciudad viva | HU-58, HU-59, HU-60 |

| Sprint | Historias | Horas |
| --- | --- | --- |
| 11 | HU-34 Barrios de la ciudad, HU-35 Dominio por zonas, HU-36 Central de despacho | 34 |
| 12 | HU-37 Negocios de barrio, HU-38 Gerentes, HU-39 Negocios de ciudad | 32 |
| 13 | HU-46 Rutas visibles, HU-47 Pasajero en disputa, HU-48 Negocios en el mapa | 34 |
| 14 | HU-49 Sede de la empresa, HU-50 Gestión de cada negocio, HU-51 Más negocios | 34 |
| 15 | HU-52 Candidatos a conductor, HU-53 Mantenimiento por taxi, HU-54 Conductor para mi taxi | 32 |
| 16 | HU-55 Más rivales, HU-56 Vencer y comprar rivales, HU-61 Los rivales compran negocios, HU-57 Vivienda con efectos y bolsa bloqueada | 44 |
| 17 | HU-40 Propiedades para arrendar, HU-41 Familia, HU-42 Trampas de Salgado | 32 |
| 18 | HU-43 Capítulo 3 y su duelo, HU-44 Capítulo 4 y su duelo, HU-45 Garaje de colección | 34 |
| 19 | HU-58 Calificación del servicio, HU-59 Recoger y dejar al pasajero, HU-60 Noticias de la ciudad | 30 |

#### HU-34 Barrios de la ciudad · A · 10 h · Sprint 11 · Hecha (PR 118)

Como jugador quiero ver el mapa dividido en barrios de Ciudad de México con nombre, para saber dónde trabajo y qué zonas me faltan.

1. El mapa se divide en barrios (`data/city/districts.json`) con nombre y color; cada esquina pertenece a un barrio.
2. Un botón "Barrios" muestra el mapa con los barrios pintados y su nombre.
3. El detalle de un pedido dice de qué barrio a qué barrio va.

#### HU-35 Dominio por zonas · A · 12 h · Sprint 11 · Hecha (PR 119)

Como jugador quiero ganarle barrios a Salgado haciendo más viajes que él, para tener una meta de conquista e ingresos pasivos.

1. Cada viaje (del jugador, sus conductores o del rival) suma en el barrio donde termina; quien tenga más viajes en la ventana de `[zones.window_days]` días controla el barrio.
2. Cada barrio controlado da un ingreso pasivo por minuto de juego (`[zones.income_per_minute]`) y la panadería gana más en barrios propios.
3. El panel de barrios muestra quién controla cada uno y cuánto falta para ganarlo; el noticiero avisa cuando se gana o se pierde uno.
4. Se guarda el marcador de cada barrio.

#### HU-36 Central de despacho · A · 12 h · Sprint 11 · Hecha (PR 120)

Como dueño de una flotilla quiero una central que asigne los pedidos a mis conductores, para que trabajen mejor sin que yo los mire.

1. Desde la etapa 4 se compra la central (mejora de la empresa con requisito padre).
2. La central usa un heap de pedidos por prioridad (pago por cuadra y tiempo restante) y asigna a cada conductor libre el mejor pedido que alcance a tiempo.
3. Con la central, los conductores rinden más (`[dispatch.efficiency_bonus]`); sin ella deciden solos como ahora.
4. Prueba de rendimiento: asignar 200 pedidos a 5 conductores en menos de 2 ms.

#### HU-37 Negocios de barrio · A · 12 h · Sprint 12 · Hecha (PR 121)

Como jugador quiero comprar negocios de barrio (frutería, floristería) además de la panadería, para tener más ingresos pasivos.

1. Catálogo de negocios en `config` con precio, ingreso por minuto y precio de subir de nivel.
2. Cada negocio sube de nivel; en los niveles hito (10, 25, 50, 100) el ingreso se multiplica.
3. Una sola decisión por negocio: precio bajo, normal o alto (más clientes o más ganancia).
4. Pantalla "Negocios" con la lista, el ingreso de cada uno y el botón de subir de nivel. La panadería de la historia aparece ahí.

#### HU-38 Gerentes · A · 10 h · Sprint 12 · Hecha (PR 122)

Como jugador quiero contratar gerentes para mis negocios, para que sigan produciendo mientras no juego.

1. Sin gerente, un negocio solo produce mientras juego; con gerente, también offline (con el tope de horas offline).
2. Cada gerente tiene salario y habilidad; un mal gerente rinde menos que jugar activo.
3. Las ganancias offline muestran lo de los negocios aparte.

#### HU-39 Negocios de ciudad · B · 10 h · Sprint 12 · Hecha (PR 135)

Como jugador quiero negocios de ciudad (taller mecánico, gasolinera, restaurante) con efectos en mi empresa, para que todo el imperio se ayude.

1. Taller propio: reparaciones más baratas y menos desgaste.
2. Gasolinera propia: gasolina más barata para el jugador y sus conductores.
3. Restaurante: más ingreso, sin efecto especial.
4. Se abren desde la etapa 3 y 4 (`[businesses.*.unlock_stage]`).

#### HU-46 Rutas visibles de flotilla y rivales · A · 10 h · Sprint 13 · Hecha (PR 136)

Como dueño de una empresa quiero ver la ruta y el pasajero de cada taxi de mi flotilla y de los rivales, para entender qué hace cada uno.

1. Cada taxi de la flotilla dibuja su ruta como el taxi del jugador: hacia el pasajero y luego al destino, con los dos puntos marcados.
2. Los taxis rivales también muestran su ruta y su pasajero, con el color de su empresa.
3. Un botón muestra u oculta las rutas para no llenar el mapa.

#### HU-47 Pasajero en disputa · A · 12 h · Sprint 13 · Hecha (PR 137)

Como jugador quiero ver cuándo dos empresas van por el mismo pasajero, para saber quién lo toma primero y reaccionar.

1. Ir por un pasajero ya no lo quita del tablero: lo toma quien llega primero a recogerlo.
2. El punto en disputa se marca en el mapa con las rutas de los que van por él y el tiempo estimado de cada uno.
3. Quien pierde la carrera queda libre y busca otro pedido; el noticiero cuenta las carreras ganadas.

#### HU-48 Negocios en el mapa · A · 12 h · Sprint 13 · Hecha (PR 138)

Como jugador quiero ver mis negocios y los que puedo comprar en el mapa, para gestionarlos tocándolos.

1. Cada negocio (incluida la panadería de Valeria) tiene un edificio en una manzana de su barrio.
2. Los que no he comprado se ven con candado y su precio; los propios, con su color y nivel.
3. Tocar un edificio abre su panel: comprar si está libre, gestionarlo si es mío.

#### HU-49 Sede de la empresa · A · 12 h · Sprint 14 · Hecha (PR 139)

Como fundador quiero una sede en el mapa que crezca de garaje a gran empresa, para gestionar todo desde ahí.

1. La sede aparece al contratar el primer conductor, como un garaje; sube de nivel (garaje, oficina, edificio, torre) con dinero y metas.
2. Cada nivel abre mejoras de la empresa y más cupos de taxis.
3. Tocar la sede abre la gestión: mejoras de la empresa, flotilla, central de despacho y resumen de ganancias.

#### HU-50 Gestión de cada negocio · A · 10 h · Sprint 14 · Hecha (PR 140)

Como dueño quiero gestionar cada negocio por completo, para decidir cuánto invierto y cuánto gano.

1. Panel por negocio con ingresos, costos (empleados, gerente, insumos) y ganancia por día de juego.
2. Contratar o despedir empleados: más empleados, más ingreso y más costo.
3. Precio, nivel y gerente se manejan desde el mismo panel.

#### HU-51 Más negocios · B · 12 h · Sprint 14 · Hecha (PR 141)

Como jugador quiero comprar empresas grandes (tecnológica, canal de TV, radio, noticiero, centro logístico), para que el imperio se ayude.

1. Tecnológica: mucho ingreso, cara de subir.
2. Canal de TV, radio y noticiero: suben la reputación y los pedidos del barrio; el noticiero propio cuenta más noticias a favor.
3. Centro logístico: más pedidos y central de despacho más rápida.
4. Se abren por etapa (`[businesses.*.unlock_stage]`).

#### HU-52 Candidatos a conductor · A · 10 h · Sprint 15 · Hecha (PR 142)

Como dueño quiero elegir entre varios candidatos a conductor, de novato a experto, para decidir cuánto pago y cuánto rinden.

1. Al contratar se muestran 3 a 5 candidatos con nombre, nivel (novato, con experiencia, experto), rendimiento, velocidad y salario por contrato.
2. Los candidatos cambian cada día de juego.
3. El conductor guarda su nivel; con viajes puede subir de nivel y pedir más salario.

#### HU-53 Mantenimiento por taxi · A · 12 h · Sprint 15 · Hecha (PR 143)

Como dueño quiero mantener cada taxi de la flotilla, para que no se dañen y rindan bien.

1. Cada taxi tiene desgaste y piezas (motor, llantas, frenos) que se gastan con los viajes.
2. Una pieza gastada baja la velocidad o sube el riesgo de daño; un taxi dañado se detiene hasta repararlo.
3. Desde la sede: reparar, cambiar piezas y ver el estado de cada taxi.

#### HU-54 Conductor para mi taxi · A · 10 h · Sprint 15 · Hecha (PR 144)

Como jugador quiero poner un conductor en mi propio taxi después de crecer, para dedicarme a dirigir la empresa.

1. Se abre con metas (etapa y número de conductores en `config`).
2. Un conductor contratado maneja el taxi del jugador y busca pedidos solo.
3. El jugador puede volver a manejar cuando quiera.

#### HU-55 Más rivales · A · 12 h · Sprint 16 · Hecha (PR 148)

Como jugador quiero competir contra varias empresas además de Grupo Salgado, para que la ciudad sea una lucha de verdad.

1. Dos empresas rivales más con nombre, color y personalidad (agresiva, prudente) en `config`.
2. El dominio por zonas y el marcador cuentan a todas las empresas.
3. El noticiero y el panel de rivales muestran a cada una.

#### HU-56 Vencer y comprar rivales · A · 12 h · Sprint 16 · Hecha (PR 150)

Como jugador quiero saber cuándo vencí a un rival y poder comprar su empresa, para ganar la hegemonía de la ciudad.

1. Un rival queda vencido si no controla ningún barrio durante `[rivals.defeat_days]` días de juego.
2. A un rival vencido se le puede comprar la empresa: sus taxis y sus barrios pasan a mí.
3. Dominar todos los barrios gana la ciudad (meta de la fase).

#### HU-61 Los rivales compran negocios · A · 10 h · Sprint 16 · Issue #149 · Hecha (PR 151)

Como jugador quiero que las empresas rivales también compren los negocios del mapa, para que la pelea por la ciudad no sea solo de taxis.

1. Cada día de juego, cada empresa rival en la calle puede comprar un negocio libre que ya esté abierto para su etapa (probabilidad en `[rival.shop_buy_chance]`).
2. Un negocio de un rival se ve en el mapa con el color de esa empresa y el jugador no lo puede comprar al precio normal: puede quitárselo pagando `[rival.shop_takeover_factor]` veces el precio.
3. Al comprar una empresa rival (HU-56) sus negocios pasan al jugador; el noticiero avisa cuando un rival compra un negocio.

#### HU-57 Vivienda con efectos y bolsa bloqueada · B · 10 h · Sprint 16 · Hecha (PR 152)

Como jugador quiero que donde vivo y lo que tengo en casa me ayude o me perjudique, y ver la bolsa como meta futura.

1. El barrio de la vivienda da efectos (cerca de la sede: menos tiempo muerto; barrio dominado por un rival: menos reputación).
2. Los objetos de la casa (cama, taller, oficina en casa) dan bonos; una casa descuidada da efectos negativos.
3. Botón "Bolsa" con candado: "Domina 2 ciudades para salir a bolsa y comprar acciones".

#### HU-40 Propiedades para arrendar · B · 12 h · Sprint 17 · Hecha (PR 153)

Como jugador quiero comprar apartamentos, casas y edificios para arrendarlos, para tener otra fuente de ingreso pasivo.

1. Propiedades en el mapa con precio; se pueden comprar para vivir (lo que ya existe) o arrendar.
2. El arriendo entra cada día de juego; los servicios se descuentan solos si hay administrador, si no hay que pagarlos a mano o la propiedad pierde valor.
3. Eventos de inquilinos con una decisión pequeña (no paga, daño, quiere renovar).
4. Plusvalía: cerca de barrios dominados la propiedad vale más al venderla.

#### HU-41 Familia · B · 10 h · Sprint 17 · Hecha (PR 154)

Como jugador quiero que la familia de Mateo (doña Rosa, Valeria y el primo Toño) me ayude, para que la historia se sienta en el juego.

1. Visitar a doña Rosa una vez por día de juego da un bono de experiencia por un rato.
2. Valeria, como contadora, baja los salarios y los impuestos un poco.
3. El primo Toño hace reparaciones más baratas antes de tener taller propio.
4. Una pantalla "Familia" con cada uno, su bono y su diálogo.

#### HU-42 Trampas de Salgado · A · 12 h · Sprint 17 · Hecha (PR 155)

Como jugador quiero que Salgado me haga trampas que pueda ver venir y defender, para que el rival se sienta peligroso pero justo.

1. El noticiero avisa un rumor antes de cada trampa.
2. Trampas: reseñas falsas (baja la reputación en un barrio), robo de un conductor (ofrece más salario) y denuncia (cierra un negocio unos días).
3. Cada trampa tiene una defensa que el jugador puede comprar o activar a tiempo (publicidad, bono de lealtad, abogado).
4. Ninguna trampa quita más de una parte de lo que tiene el jugador.

#### HU-43 Capítulo 3 "La flotilla" y su duelo · A · 12 h · Sprint 18 · Hecha (PR 156)

Escenas del capítulo 3: contrata a sus primeros conductores, Salgado le roba a sus dos mejores y Valeria lo convence de no rendirse. Duelo: retener a su equipo mientras Salgado ofrece más.

#### HU-44 Capítulo 4 "La empresa" y su duelo · A · 12 h · Sprint 18 · Hecha (PR 156)

Escenas del capítulo 4: funda Rivas Movilidad y pelea barrios; Salgado lo acusa ante la alcaldía y le congelan una sede; un abogado y su reputación lo absuelven. Duelo: licitación de la alcaldía por el transporte del aeropuerto.

#### HU-45 Garaje de colección · B · 10 h · Sprint 18 · Hecha (PR 157)

Como jugador quiero un garaje con todos los carros que he tenido y los clásicos que gano, para ver cómo creció mi personaje.

1. Cada carro comprado o ganado queda en el garaje con su ficha.
2. 12 carros al lanzamiento; algunos clásicos se ganan en retos y duelos.
3. Completar una colección da un bono pequeño y lingotes.

#### HU-58 Calificación del servicio · A · 12 h · Sprint 19 · Issue #145 · Hecha (PR 159)

Como jugador quiero que cada pasajero califique mi servicio y deje un comentario, para saber qué mejorar y que la reputación dependa de cómo trabajo.

1. Al terminar un viaje el pasajero da de 1 a 5 estrellas según: si llegué tarde a recogerlo, si el taxi se quedó sin gasolina con él a bordo y el confort del carro (un taxi básico sin mejoras da menos).
2. La calificación sube o baja la reputación (pesos en `[service]`); quedarse sin gasolina o recoger tarde siempre la baja.
3. Se muestra la calificación con un comentario corto del pasajero (textos en es y en), y un promedio de servicio en el perfil.
4. Los viajes de los conductores de la flotilla también se califican con las mismas reglas.

#### HU-59 Recoger y dejar al pasajero · A · 8 h · Sprint 19 · Issue #146 · Hecha (PR 158)

Como jugador quiero ver cuándo recojo y cuándo dejo al pasajero, para que el viaje se sienta real y no salga solo hacia el destino.

1. Al llegar al origen aparece un diálogo "Recoger a [pasajero]" y el taxi no sale hasta tocarlo (con un tiempo máximo en `[orders]`; si pasa, cuenta como recogida tarde para HU-58).
2. Al llegar al destino aparece "Dejar a [pasajero]" con el pago y la calificación del viaje.
3. Los pasajeros recurrentes y los duelos usan el mismo diálogo.

#### HU-60 Noticias de la ciudad · B · 10 h · Sprint 19 · Issue #147 · Hecha (PR 160)

Como jugador quiero noticias de tráfico, orden público y la bolsa, para que la ciudad se sienta viva y las noticias me ayuden a decidir.

1. Noticias de tráfico que avisan de calles lentas o cierres por un rato (cambian el peso de esas calles en las rutas).
2. Noticias de orden público (marchas, operativos) que bajan los pedidos de un barrio por un rato.
3. Noticias de la bolsa (subidas y bajadas de empresas ficticias) como adelanto de la bolsa bloqueada de HU-57; sin efecto en el juego hasta que se abra.
4. Frecuencias y duraciones en `[news]`; textos en es y en.

### Fase 4: Prestigio y monetización

Refinada el 15 dic 2026, con la fase 3 instalada y sus pruebas manuales pasadas. jhonnatan pidió seguir de una vez con los sprints. Las integraciones reales (Google Play Billing, AdMob, Play Games, Supabase, Sentry) necesitan cuentas de jhonnatan; mientras tanto cada una se programa detrás de una interfaz de `services/` con su versión falsa, y la real se conecta cuando exista la cuenta. Nada de lo que se compra da ventaja contra los rivales.

| Épica | Historias |
| --- | --- |
| E4-1 Prestigio | HU-62, HU-63, HU-64 |
| E4-2 Tienda y recompensas | HU-65, HU-66, HU-67 |
| E4-3 Anuncios | HU-68, HU-69 |
| E4-4 Servidor | HU-70 |
| E4-5 Ranking y analítica | HU-71, HU-72 |
| E4-6 Publicación | HU-73 |
| E4-7 Pulido y competencia | HU-74 a HU-81 |

| Sprint | Historias | Horas |
| --- | --- | --- |
| 20 | HU-62 Vender o delegar la ciudad, HU-63 Bonos de Influencia, HU-64 Usos de los lingotes | 34 |
| 21 | HU-75 Carros y pasajeros con mejor aspecto, HU-76 Edificios y letreros, HU-74 Mapa con cara de Ciudad de México | 36 |
| 22 | HU-66 Pase de temporada (sin la compra del premium), HU-67 Logros y cofres de etapa, HU-81 Avatar del jugador | 30 |
| 23 | HU-77 Todas las empresas pelean la hegemonía, HU-78 Cuándo se pierde, HU-79 Fundación de las empresas | 32 |
| 24 | HU-80 Economía de los negocios | 12 |
| Al final | HU-65 Tienda, HU-68 Anuncios, HU-69 Consentimiento, HU-70 Servidor, HU-71 Ranking, HU-72 Analítica, HU-73 Publicación | 92 |

**Orden (15 dic):** jhonnatan mandó referencias de arte (taxi, ciudad y pasajero en `/mnt/project-files/arte/referencias/`); el pulido visual sube al sprint 21 para verlo antes en el celular.

**Decidido por jhonnatan (15 dic):** todo lo que necesita una cuenta o configuración suya (AdMob, consentimiento, Supabase, ranking, analítica, compras reales, publicación) queda para el final, cuando el juego esté más pulido. Primero va lo que se puede terminar sin eso y el pulido visual y de competencia (E4-7) que pidió el mismo día.

#### HU-62 Vender o delegar la ciudad · A · 12 h · Sprint 20 · Issue #162 · Hecha (PR 175)

Como jugador quiero, al ganar la ciudad, venderla o dejarla a un CEO, para ganar Influencia y empezar de nuevo más fuerte.

1. Con la ciudad ganada (HU-56) aparece la opción en la sede: vender o delegar, con lo que da cada una antes de elegir.
2. Vender da más Influencia (según el valor de la empresa, en `[prestige]`) y reinicia la ciudad: dinero, flotilla, negocios, barrios y rivales vuelven al inicio.
3. Delegar da menos Influencia y deja un ingreso pasivo pequeño por minuto que sigue en la partida nueva.
4. Se conservan nivel, título, ropa, colección, familia, lingotes e Influencia. La historia no se repite.
5. Pide confirmación y se guarda (sección nueva opcional del guardado).

#### HU-63 Bonos de Influencia · A · 12 h · Sprint 20 · Issue #163 · Hecha (PR 184)

Como jugador quiero gastar Influencia en bonos permanentes, para que cada ciudad nueva vaya más rápido.

1. Pantalla de Influencia con bonos por niveles: más pago por viaje, gerentes y conductores más baratos, más horas offline, taxi inicial mejor.
2. Cada nivel cuesta más Influencia (curva en `[prestige.bonuses]`) y el efecto se ve antes de comprar.
3. Los bonos duran para siempre (sobreviven a vender la ciudad) y se guardan.

#### HU-64 Usos de los lingotes · A · 10 h · Sprint 20 · Issue #164 · Hecha (PR 185)

Como jugador quiero gastar lingotes en comodidad, para que valga la pena ganarlos.

1. Reparar el taxi al instante, llenar el tanque donde esté y terminar ya una mejora de la sede o de la casa.
2. Ampliar las horas offline (hasta el tope del diseño) y pintura de carros (solo cosmético).
3. Precios en `[gold]`; nada da ventaja directa contra los rivales.

#### HU-74 Mapa con cara de Ciudad de México · A · 14 h · Sprint 21 · Issue #177 · Hecha (PR 189 y PR 190, calles reales de OpenStreetMap)

Como jugador quiero que el mapa se parezca a la Ciudad de México, para sentir que construyo mi imperio en una ciudad real.

1. Barrios con nombres y estilo de colonias reales (Centro, Roma, Condesa, Polanco, Coyoacán, Santa Fe…), avenidas anchas (Reforma, Insurgentes) además de calles, y lugares reconocibles dibujados (Zócalo, Ángel de la Independencia, Bellas Artes, Chapultepec).
2. Parques, glorietas y camellones con árboles; colores de cada colonia distintos.
3. Arte de relleno de Claude dibujado en código; jhonnatan puede reemplazarlo por su arte sin tocar la lógica (texturas en `assets/art/`).

#### HU-75 Carros y pasajeros con mejor aspecto · A · 10 h · Sprint 21 · Issue #178 · Hecha (PR 186)

Como jugador quiero que los taxis se vean bien, para que dé gusto mirar mi flotilla.

1. Taxi con forma de carro (techo, vidrios, ruedas, luces, letrero de taxi) y colores de taxi de la CDMX (rosa y blanco) para el jugador.
2. Cada empresa rival con su color y su logo en el techo; los carros giran según la calle por la que van.
3. Los modelos del garaje de colección y de la agencia se distinguen entre sí.
4. Los pedidos en la calle son pasajeros animados (personaje que saluda con la mano, con maleta o bolsa y un globito con el ícono de taxi) en vez de puntos; los especiales (Aurelio, Camila…) se reconocen.

#### HU-76 Edificios variados y letreros de negocios · A · 12 h · Sprint 21 · Issue #179 · Hecha (PR 188)

Como jugador quiero ver edificios y que cada negocio tenga su letrero, para reconocer en el mapa qué es de quién.

1. Las manzanas tienen edificios variados (casas, edificios de varios pisos, torres en Polanco y Santa Fe) en vez de bloques planos.
2. Cada negocio se dibuja como su edificio con un letrero con su nombre (Panadería Valeria, Frutería, Radio…) y el color del dueño.
3. La sede de cada empresa muestra su nombre y logo en un letrero.
4. Las gasolineras se ven como estación: techo con letrero, bombas numeradas y carros cargando (referencia de jhonnatan en `arte/referencias/gasolinera_referencia.jpg`).

#### HU-77 Todas las empresas pelean la hegemonía · A · 12 h · Sprint 23 · Issue #180 · Hecha (PR 192)

Como jugador quiero que todas las empresas rivales compitan entre sí y conmigo, no solo Salgado, para que la ciudad se sienta viva.

1. Halcón y Valle también disputan barrios y negocios, entre ellas, con Salgado y con el jugador, cada una con su estilo.
2. Un tablero de hegemonía muestra el porcentaje de la ciudad de cada empresa y cómo va cambiando.
3. Noticias cuando una empresa le quita un barrio o un negocio a otra.

#### HU-78 Cuándo pierde un rival y cuándo pierde el jugador · A · 10 h · Sprint 23 · Issue #181 · Hecha (PR 192)

Como jugador quiero saber claramente cuándo una empresa queda fuera y cuándo estoy perdiendo yo, para tomar decisiones a tiempo.

1. Regla visible de derrota de un rival (sin barrios ni negocios por X días, o en quiebra) con barra de "peligro" en su ficha.
2. El jugador puede perder la hegemonía: avisos cuando baja de cierto porcentaje y una consecuencia clara si lo sacan (pierde la sede y vuelve a empezar la ciudad, sin perder lo personal).
3. Pantalla de victoria o derrota con el resumen.

#### HU-79 Fundación de las empresas · B · 10 h · Sprint 23 · Issue #182 · Hecha (PR 192)

Como jugador quiero ver cuándo se fundó mi empresa y las de los rivales, para que la historia de la ciudad tenga momentos.

1. Al comprar el primer taxi propio se funda la empresa del jugador: nombre (elige uno) y logo, viñeta y noticia.
2. Cada rival tiene fecha de fundación y aparece en el mapa con su sede; las nuevas (si llegan) se anuncian en las noticias.
3. La ficha de cada empresa muestra fundación, barrios, negocios, carros y valor.

#### HU-80 Economía de los negocios · A · 12 h · Sprint 24 · Issue #183 · Hecha (PR 193)

Como jugador quiero que los negocios sean una decisión de economía interesante, no solo comprar y esperar.

1. Ingresos que dependen del barrio, del precio que pongo, de la competencia cercana y de la hora (y de las noticias de la ciudad).
2. Costos claros (sueldos, insumos, arriendo) y gráfico simple de ganancia por día; un negocio puede dar pérdida si se maneja mal.
3. Revisado con el modelo económico (`docs/balance/`) para que comprar un negocio se pague en un tiempo razonable.

#### HU-65 Tienda · A · 12 h · Al final · Issue #165

Como jugador quiero una tienda para comprar lingotes, el paquete de inicio y quitar los anuncios.

1. Interfaz `StoreService` con versión falsa (pruebas y desarrollo) y real (Google Play Billing vía plugin en `addons.lock.json`, cuando exista la cuenta de Play Console).
2. Paquetes de lingotes, paquete de inicio (una vez, se ofrece en la etapa 2) y "Sin anuncios" (compra única).
3. Una compra se entrega una sola vez aunque se cierre la app a mitad (compras pendientes y reintento).

#### HU-66 Pase de temporada · B · 12 h · Sprint 22 · Issue #166 · Hecha (PR 191)

Como jugador quiero un pase mensual con camino gratis y premium, para tener metas cada mes.

1. Puntos del pase por retos diarios y logros; niveles con premio en el camino gratis y en el premium.
2. El premium se compra en la tienda; la temporada dura un mes de calendario y se reinicia.
3. Premios de dinero, lingotes y cosméticos; nada da ventaja contra los rivales.

#### HU-67 Logros y cofres de etapa · B · 10 h · Sprint 22 · Issue #167 · Hecha (PR 191)

Como jugador quiero logros permanentes y un cofre al subir de etapa, para que cada hito se note.

1. Logros (primer millón, 100 viajes con lluvia, primer barrio dominado, etc.) con dinero, lingotes y puntos del pase.
2. Al pasar de etapa se entrega un cofre con premios fijos y visibles (nunca al azar).

#### HU-81 Avatar del jugador · B · 8 h · Sprint 22 · Issue #187 · Hecha (PR 191)

Como jugador quiero elegir quién soy (hombre o mujer) y verlo en mi perfil, para que el personaje tenga identidad.

1. Al poner el nombre se elige un avatar (al menos uno de hombre y uno de mujer) con el estilo de la referencia de jhonnatan (`arte/referencias/personajes_referencia.jpg`).
2. El avatar se ve en el Perfil y se puede cambiar ahí entre 6 a 8 avatares (pelo, tono de piel, ropa distintos).
3. El avatar se guarda en la partida.

#### HU-68 Anuncios recompensados · A · 14 h · Al final · Issue #168

Como jugador quiero ver un video opcional a cambio de un premio, para avanzar sin pagar.

1. Interfaz `AdService` con versión falsa y real (AdMob vía plugin, cuando exista la cuenta).
2. Cofre publicitario cada pocas horas; duplicar ganancias offline; duplicar un reto; reparar al instante.
3. Límite diario en `[ads]`; con "Sin anuncios" los premios se dan sin video.

#### HU-69 Consentimiento y privacidad · A · 10 h · Al final · Issue #169

Como jugador quiero decidir qué datos comparto, como exige la ley y la tienda.

1. Pantalla de consentimiento (UMP de Google en la versión real) antes de cargar anuncios o analítica.
2. Política de privacidad enlazada desde Ajustes, y opción para cambiar el consentimiento.
3. Menores de edad: anuncios no personalizados (público 13+).

#### HU-70 Hora confiable y compras validadas · A · 12 h · Al final · Issue #170

Como dueño del juego quiero validar las compras y la hora en un servidor, para frenar trampas con el reloj y compras falsas.

1. Proyecto Supabase con una función que valida el recibo de Google Play y entrega la compra.
2. Hora del servidor para la recompensa diaria y las ganancias offline; sin red se usa la hora local con los topes actuales.
3. Claves fuera del repositorio.

#### HU-71 Ranking · B · 8 h · Al final · Issue #171

Como jugador quiero compararme con otros jugadores, para tener una meta más allá de la IA.

1. Interfaz `RankingService` con versión falsa y real (Google Play Games).
2. Tablas de valor de la empresa e Influencia total; se envía al guardar.

#### HU-72 Analítica y errores · B · 10 h · Al final · Issue #172

Como equipo queremos saber dónde se traban los jugadores y qué falla, para mejorar el juego.

1. Eventos de analítica (retención, etapa, compras, anuncios vistos) solo con consentimiento.
2. Reporte de errores (Sentry) en las versiones de prueba y de tienda.

#### HU-73 Publicación en Play Store · A · 12 h · Al final · Issue #173

Como equipo queremos publicar el juego, para la prueba cerrada y el lanzamiento.

1. Pipeline que arma el AAB firmado en el CI (la clave fuera del repositorio).
2. Checklist de Play Console: ficha, clasificación de contenido, seguridad de datos, política de privacidad.
3. Pantalla de créditos y licencias de terceros.
