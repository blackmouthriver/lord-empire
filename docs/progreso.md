# Progreso

Bitácora del proyecto. Al empezar una sesión se lee "Estado actual"; al terminarla se actualiza y se agrega una entrada arriba en "Bitácora".

## Estado actual

- **Fase:** 0, fundación (15 dic 2026 a 3 ene 2027).
- **Hecho:** repositorio con estructura, CI en verde, backlog del MVP, documentos de memoria, skills de Claude, prueba de rendimiento lista, modelo económico v1 (`docs/balance/modelo-economico.xlsx`) con todas las metas en OK.
- **En curso:** sprints 1 a 4 terminados (PR 47 a 73) y sus pruebas manuales pasadas en el motorola edge 30 neo (la agencia de alquiler no se vio en el celular porque la partida ya tenía taxi). Falta repetir todo en el Moto G22. Sprint 5: precios nuevos y barra de nivel en dos filas (PR 75 fusionado), HU-22 Flotilla (PR 76), HU-20 Mejoras del taxi (PR 77) fusionadas; HU-21 Vivienda (PR 78) fusionadas y probadas en el celular.
- **Siguiente:** fase 2 (Rival), sprints 7 y 8 hechos (HU-23 a HU-27) fase 2 terminada y probada en el celular (13 de 13 pruebas manuales pasaron). Fase 3 refinada: sprints 11 a 14, HU-34 a HU-45; sprint 11 terminado (HU-34 a HU-36); sprint 12 terminado (HU-37 a HU-39). jhonnatan mandó 17 mejoras de estrategia y economía y decidió meterlas en la fase 3: sprints 13 a 16 (HU-46 a HU-57, issues 123 a 134); los sprints 13 y 14 originales pasan a 17 y 18. Sprint 13 terminado (HU-46 a HU-48); sprint 14 terminado (HU-49 a HU-51); sprint 15 terminado (HU-52 a HU-54); sprint 16 terminado (HU-55, HU-56, HU-61 y HU-57); sprint 17 terminado (HU-40 a HU-42); sprint 18 terminado (HU-43 a HU-45); sprint 19 terminado (HU-58 a HU-60): fase 3 programada completa, instalada y con todas sus pruebas manuales pasadas; tras las pruebas se arreglaron botones que perdían toques y se rediseñó la pantalla (barra de navegación abajo, mapa entre barras, Pausa/Salir/Empezar de nuevo en Ajustes); jhonnatan agregó 3 mejoras más como sprint 19 (HU-58 a HU-60, issues 145 a 147). jhonnatan pidió encadenar los sprints y hacer las pruebas manuales al final de la fase; deja sus sugerencias para el final de todas las fases. F0-05 y F0-06 siguen pendientes.
- **Fase 4 refinada (15 dic):** prestigio y monetización, HU-62 a HU-73 (issues 162 a 173), sprints 20 a 24. Las integraciones reales (Play Billing, AdMob, Play Games, Supabase, Sentry) esperan las cuentas de jhonnatan; se programan con servicios falsos.
- **Fase 4 en curso:** HU-62, HU-63 y HU-64 hechas (vender o delegar la ciudad; bonos de Influencia; usos de los lingotes). HU-75, HU-76 y HU-74 hechas: sprint 21 (pulido visual) terminado; el mapa ahora usa las calles reales de CDMX (OpenStreetMap, ADR 0007). Sprint 22 terminado (HU-66 pase gratis, HU-67 logros y cofres, HU-81 avatar). Sprint 23 terminado (HU-77 a HU-79: hegemonía entre todas las empresas, derrota del jugador, fundación). Sprint 24 terminado (HU-80 economía de los negocios): la parte de la fase 4 que no pide cuentas de jhonnatan está completa; sigue instalarla en el celular con sus pruebas manuales. Lo de cuentas (HU-65, HU-68 a HU-73) queda al final. jhonnatan pidió avatar de hombre o mujer en el Perfil: HU-81 (issue 187) en el sprint 22. Lo que pide cuentas de jhonnatan queda al final; se agregó la épica E4-7 de pulido visual y competencia (HU-74 a HU-80, sprints 22 a 24). Antes de seguir, la barra de abajo pasó a 5 pestañas con ícono (Mapa, Taxi, Empresa, Vida, Ajustes) a pedido de jhonnatan.
- **Arreglo (16 dic):** la fase 4 instalada se cerraba en el celular (el controlador gráfico Adreno se caía): el mapa real hacía unas 9000 llamadas de dibujo por cuadro. Ahora el mapa se dibuja en bloques de triángulos (BatchCanvas) y quedan unas 185.
- **Bloqueos:** ninguno.

## Bitácora

### 16 dic 2026 (Arreglo: el juego no abría en el celular)

- Síntoma: tras instalar la fase 4, el juego se cerraba a los ~25 s en el motorola edge 30 neo. Logcat: SIGSEGV dentro de libGLESv2_adreno.so (hilo GL), sin errores de script.
- Causa: el mapa real (PR 190) dibuja cada edificio, sombra, árbol, banqueta y tramo de calle con su propia llamada de dibujo; en Compatibility eran ~9000 por cuadro (27 000 con zoom alejado).
- Arreglo: `scenes/city/batch_canvas.gd` junta rectángulos, polígonos, círculos y líneas en listas de triángulos; cada pedazo del mapa (MapChunk) manda todo de una vez. BuildingArt, BlockArt y TerrainArt dibujan sobre BatchCanvas. Resultado: 185 llamadas por cuadro (282 con zoom alejado), mismo aspecto.
- Pruebas: 964 en verde. Regla nueva: el arte del mapa se dibuja sobre BatchCanvas, no con draw_* sueltos.

### 16 dic 2026 (Sprint 24: economía de los negocios)

- HU-80: la venta de cada negocio depende de la demanda: barrio (propio ×1,2, rival ×0,8), competencia de negocios rivales en el barrio (pesa el doble con precio alto y la mitad con precio bajo), horas pico por negocio y marchas del noticiero. Offline usa el promedio del día.
- Costos: se suma el arriendo (0,5 % del precio por hora). Un negocio mal manejado da pérdida.
- Gráfico de ganancia por día (últimos 7 días y hoy) en la gestión de cada negocio. Se guarda en la sección opcional "shop_history".
- Revisión en `docs/balance/negocios.md`: cada negocio se paga entre 4 y 18 horas de juego activo (meta de 3 a 24 h, con prueba). La simulación de 30 días sigue en verde.
- Valores propuestos por Claude, sin confirmar.

### 16 dic 2026 (Sprint 23: la lucha por la ciudad)

- HU-77: tablero de hegemonía en el panel de rivales con la parte de la ciudad de cada empresa (barrios valen 1 y negocios 0,5) y la flecha contra el día anterior. Las empresas rivales también se quitan negocios entre ellas según su estilo (agresiva 1,5; equilibrada 1; conservadora 0,5). Noticias cuando una rival le quita un barrio o un negocio a otra. Autoload `CityRace`.
- HU-78: un rival queda vencido con 3 días sin barrios (barra de peligro en su ficha). El jugador pierde la ciudad si una empresa tiene el 60 % durante 3 días seguidos: aviso diario, "(!)" en Rivales, y al perder la sede vuelve a garaje y los barrios empiezan de cero; dinero, casa, carros y negocios se quedan. Pantalla de victoria o derrota con el resumen. La quiebra por dinero de los rivales no se hizo porque los rivales no llevan caja.
- HU-79: al comprar el primer taxi propio se funda la empresa (nombre y uno de 6 logos), con viñeta y noticia; partidas de antes la fundan al abrir. Las rivales tienen año de fundación (Salgado 1987, Halcón 2009, Valle 2016), sede en el mapa con su color y letrero, y noticia al llegar a la ciudad. Ficha de cada empresa con fundación, barrios, negocios, carros y valor.
- Guardado: secciones opcionales "city_race" y "founding" (`core/save/race_sections.gd`).
- Valores y textos propuestos por Claude, sin confirmar.

### 16 dic 2026 (Sprint 22: pase, logros y avatar)

- HU-66: pase de temporada mensual con 20 niveles. Se ganan puntos con cada reto diario (+40) y con los logros; 100 puntos por nivel. La parte gratis se cobra en la pantalla Metas (pestaña Vida). La fila premium se muestra con el aviso "llega con la tienda" porque su compra queda para el final. Autoload `SeasonPass`.
- HU-67: 10 logros (viajes, lluvia, barrios, conductores, negocios, millón, nivel 30) con premio y puntos de pase, y un cofre fijo al llegar a cada etapa. Autoload `Achievements`. Las estadísticas nunca bajan.
- HU-81: 8 avatares (4 hombres y 4 mujeres) inspirados en la referencia de jhonnatan. Se eligen en la pantalla del nombre y se cambian en el Perfil. Se guardan en la sección "avatar".
- Guardado: secciones opcionales "season_pass", "achievements" y "avatar" (`core/save/goal_sections.gd`), sin cambio de versión.
- Valores y textos propuestos por Claude, sin confirmar.

### 16 dic 2026 (Mapa con calles reales de CDMX)

- jhonnatan eligió calles reales de OpenStreetMap. Datos de Overture Maps convertidos con `tools/maps/` a `data/maps/cdmx.json`: 1195 cruces, 1604 calles con forma y nombre, parques, agua, 6164 lotes de relleno, 12 gasolineras.
- El juego pasó de cuadrícula a posiciones: `CityGraph.node_position/nearest_node/path_blocks`, `CityLayout` con `block_px`, barrios por centro, lugares con punto. Se quitaron `barrio_01.json`, `districts.json` y `landmarks.json`.
- Mapa dibujado por pedazos (`MapChunk`), calles con ancho por clase, nombres de calles, glorieta del Ángel; edificios del juego en el lote libre más cercano a su cruce (`BuildingSpots`).
- Pedidos cerca del taxi y con tope de distancia; simulación de 30 días: primera contratación en el minuto 36,9 (meta 25 a 40). Crédito de OpenStreetMap en Ajustes.
- Edificios con perspectiva (pedido de jhonnatan, referencia `ciudad_perspectiva_referencia.jpg`): `scenes/city/building_art.gd` dibuja sombra, fachada con ventanas y techo corrido hacia arriba; las casas tienen techo de dos aguas y jardín. Los edificios van encima de las calles.
- 897 pruebas en verde.

### 16 dic 2026 (Mapa menos cuadrado, pedido de jhonnatan)

- jhonnatan no quería el mapa cuadrado. Cada intersección se mueve un poco (`node_offsets` en `data/maps/barrio_01.json`): calles inclinadas, manzanas de formas distintas y Reforma en diagonal. Las conexiones no cambian, así que la IA de los taxis sigue igual.
- `CityLayout`: `block_quad`, `block_rect`, `place_in_block` y `grid_point`; los edificios se acomodan dentro de su manzana y se achican si no caben.
- `scenes/city/terrain_art.gd`: orilla irregular de la ciudad sobre cerros, río de la Piedad con puentes y glorieta del Ángel en el cruce de Reforma e Insurgentes; Chapultepec con lago.
- La gasolina se gasta por cuadra (`RouteWalker.blocks_at`), no por largo dibujado.
- 898 pruebas en verde.

### 16 dic 2026 (HU-74 Mapa con cara de CDMX)

- `data/city/landmarks.json` + `core/map/city_landmarks.gd` (CityLandmarks, en `World.landmarks`): lugares reconocibles por manzana y avenidas con nombre.
- `scenes/city/landmark_art.gd`: bosque de Chapultepec con su castillo (4 manzanas), el Ángel en glorieta junto a Reforma e Insurgentes, Bellas Artes y el Zócalo con la bandera en el Centro. Texturas en `assets/art/landmarks`.
- Avenidas Reforma (fila 8) e Insurgentes (columna 4) más anchas, con camellón, árboles y su nombre; las aceras toman el color de su colonia.
- Candado de los negocios movido al techo para no tapar el letrero; "GASOLINA" cabe en el letrero.
- La cuadrícula de calles no cambia (la IA de los taxis va por esquinas).
- 892 pruebas en verde.

### 16 dic 2026 (HU-76 Edificios y letreros)

- `scenes/city/block_art.gd` rellena cada manzana libre con casas de techos de colores, edificios medianos, una torre o un parque, siempre igual para la misma celda; las manzanas con negocio, casa, sede o gasolinera quedan con pasto y un árbol.
- Los negocios usan techo del color del dueño (gris si está bloqueado, color del rival si es suyo), fachada con toldo y letrero con su nombre; la panadería dice "Panadería".
- La sede del jugador lleva un letrero amarillo "Taxis <nombre>"; las sedes de los rivales llegan con HU-79.
- Gasolineras con techo, letrero "GASOLINA" y bombas. Texturas en `assets/art/buildings`, reemplazables por el arte de jhonnatan.
- jhonnatan mandó la referencia de personajes (hombre y mujer): nueva HU-81 Avatar del jugador (issue 187), sprint 22.
- 886 pruebas en verde.

### 16 dic 2026 (HU-75 Carros y pasajeros)

- `scenes/city/street_art.gd` dibuja carros y pasajeros con texturas SVG en `assets/art/cars` y `assets/art/people` (reemplazables por el arte de jhonnatan): 3 formas (compacto, sedán, ejecutivo) según `[car_art.shapes]`, carrocería blanca teñida, letrero y franja de taxi; rivales con la inicial de su empresa en el techo; flotilla con la pintura del jugador.
- Los pedidos son pasajeros que saludan (2 cuadros) con globito de taxi, camisa del color del pedido y el anillo de tiempo a los pies.
- jhonnatan mandó más referencias (gasolinera, mapa de la CDMX); quedan en HU-76 y HU-74.
- 882 pruebas en verde.

### 16 dic 2026 (HU-64 Usos de los lingotes)

- Autoload `GoldShop` y regla `core/gold/gold_rules.gd`: reparar el taxi ya (3 lingotes), llenar el tanque donde esté (2), +1 hora offline (10, crece ×1,5, tope 6) y 6 pinturas del taxi (0 a 15, solo se ven). Pantalla "Lingotes" en la pestaña Taxi. Sección "gold" opcional en el guardado.
- Nueva prueba de arquitectura `test_scripts_load.gd`: carga todos los scripts de escenas y gestores (un error de sintaxis en CompanyLinks pasó el CI sin ella).
- jhonnatan mandó referencias de arte (taxi, ciudad, pasajero); el pulido visual sube al sprint 21.
- 879 pruebas en verde.

### 16 dic 2026 (HU-63 Bonos de Influencia y backlog)

- Autoload `InfluenceBonuses` (hereda de `UpgradeShop`, cobra en Influencia): tarifa +5 %/nivel, personal -4 %/nivel, +1 h offline/nivel, +$1.000 al empezar cada ciudad/nivel; 10 niveles, costo base 5-15 con crecimiento 1,5. Se abren desde la sede (botón "Bonos de Influencia") y se guardan en la sección "prestige".
- El panel "Mientras no estabas" avisa los taxis dañados: su conductor cobra sin trabajar (explica una pérdida offline que vio jhonnatan).
- jhonnatan decidió dejar para el final todo lo que requiere sus cuentas (HU-65, HU-68 a HU-73) y pidió mejoras visuales y de competencia: épica E4-7, HU-74 a HU-80 (issues 177 a 183).
- 865 pruebas en verde.

### 15 dic 2026 (Barra de abajo en 5 pestañas)

- Pedido de jhonnatan tras ver la pantalla nueva: la barra de abajo tenía demasiados botones sueltos. Quedan 5 pestañas con ícono: Mapa (capas Rutas, Negocios y Barrios), Taxi (mi taxi, mejoras, agencia), Empresa (flotilla, negocios, barrios, rival, sede), Vida (casa, perfil, familia, premios) y Ajustes.
- La barra de arriba usa íconos (billete, estrella, bomba de gasolina) en vez de palabras, con texto blanco y contorno. El botón "Hoy" pasa a "Premios" en Vida y en Perfil, con "(!)" si hay algo por reclamar.
- La prueba de FPS sale de la barra y queda en Ajustes > Desarrollador, solo en compilaciones de depuración.
- 856 pruebas en verde (7 nuevas en `test/integration/test_nav_bar.gd`).

### 15 dic 2026 (HU-62 Vender o delegar la ciudad)

- `PrestigeRules` (core/prestige) y autoload `Prestige` (`[prestige]`): valor de la empresa = dinero + carros × 2.000 + niveles de negocios × 1.500 + barrios × 3.000 + niveles de sede × 5.000. Vender da 10 × raíz(valor / 1.000) de Influencia; delegar da el 40 % de eso y un ingreso de 0,05 % del valor por minuto que sigue en la ciudad nueva.
- Al irse, la ciudad vuelve a empezar (taxi, dinero, flotilla, sede, mejoras de la empresa, negocios, propiedades, barrios, rivales, trampas y duelos) y se abre la agencia. Se conservan nivel, título, vivienda, familia, colección, historia, retos, lingotes e Influencia.
- La sede muestra la Influencia y, con la ciudad ganada, Vender y Delegar con lo que da cada uno; cada botón pide un segundo toque.
- Guardado: sección opcional `prestige` en `LateSections`.
- De paso, dos ideas de la sesión del PC: zona muerta de 24 px en todas las listas (un temblor del dedo ya no cancela el botón) y "Contratar" siempre visible en la flotilla, desactivado con "primero compra un carro libre".
- 849 pruebas en verde.

### 15 dic 2026 (Fase 4 refinada)

- jhonnatan pidió seguir de una vez con los sprints. Fase 4 refinada en 6 épicas, 12 historias (HU-62 a HU-73, issues 162 a 173) y 5 sprints (20 a 24): prestigio primero (no necesita cuentas externas), luego tienda, pase, logros, anuncios, consentimiento, servidor, ranking, analítica y publicación.

### 15 dic 2026 (Arreglos tras las pruebas de la fase 3)

- jhonnatan: todas las pruebas manuales de la fase 3 pasaron, pero algunos botones no respondían o había que tocarlos varias veces, el menú y las noticias tapaban el mapa y faltaban pausa, salir y restablecer.
- Causa de los toques perdidos: varios paneles (negocios, flotilla, casa, rival, alquiler, mantenimiento, propiedades, familia, colección) se volvían a armar en cada cambio de dinero o de conductores; si pasaba entre tocar y soltar, el botón se borraba y el toque se perdía. Nuevo `RefreshGate`: el panel pide el refresco y se hace con el dedo levantado, a lo más cada 0,5 s.
- "Comprar mi taxi" desactivado ahora dice por qué (`Garage.own_taxi_block_key`): viaje en curso, deuda de renta, falta dinero o falta alquilar.
- Pantalla: arriba dinero/reputación/gasolina y nivel; abajo noticias y una barra de navegación (`NavBar`) con las vistas del mapa (Rutas, Negocios, Barrios) y las secciones (Taxi, Flotilla, Casa, Rival, Perfil, Ajustes). Barras opacas; medidas en `HudLayout`. La cámara deja libre ese espacio (`CameraLimits.usable_size` e `inset_offset`) para que se pueda ver todo el mapa con arrastre y zoom.
- Ajustes: Pausa (pantalla de pausa con Continuar; `Lifecycle.pause_game/resume_game`), Guardar y salir, y Empezar de nuevo con confirmación (`SaveGame.erase_all` borra partida y respaldos y cierra el juego).
- 835 pruebas en verde.

### 15 dic 2026 (HU-60 Noticias de la ciudad)

- `CityEvent` (core/news) y autoload `CityNews` (`[city_news]`): cada hora de juego hay 50 % de que pase algo, con máximo 2 noticias a la vez. Tráfico (una calle pesa ×3 por 3 min de juego), cierre por obras (×50 por 2 min: las rutas la evitan), marcha u operativo en un barrio (se van los pedidos libres de ahí y el 70 % de los nuevos no sale, por 4 min) y bolsa (sube o baja hasta 12 % una empresa ficticia; solo noticia hasta que se abra la bolsa). `Weather` multiplica el peso de las calles por el tráfico de las noticias. No se guardan: al volver la ciudad está tranquila.

### 15 dic 2026 (HU-58 Calificación del servicio)

- `ServiceRating` (core/trips) y autoload `Ratings` (`[service]`): cada viaje recibe de 1 a 5 estrellas. Se restan 2 por llegar tarde, 1 por recogida tarde (HU-59) y 1 por taxi incómodo (compacto o taxi propio con menos de 3 niveles de mejoras); quedarse sin gasolina con el pasajero a bordo es 1 estrella. Reputación por estrellas: -2, -1, 0, +1, +2, y la recogida tarde o la gasolina siempre la bajan. La calificación reemplaza al +1/-1 de llegar a tiempo o tarde. El diálogo de "Dejar" muestra las estrellas y el comentario; el Perfil muestra el promedio. Los viajes de la flotilla también se califican (los novatos dan una estrella menos) y solo las malas notas mueven la reputación. Las secciones nuevas del guardado (familia, trampas, colección, servicio) pasaron a `LateSections` para que `ProgressionSnapshot` no pase de 400 líneas.

### 15 dic 2026 (HU-59 Recoger y dejar al pasajero)

- `Trip` tiene la fase nueva `AT_PICKUP` (al final del enum para no cambiar los guardados): al llegar al origen el taxi espera y aparece "Recoger a ..." (`TripDialog`). Mientras espera, el reloj del viaje no corre; si pasan 8 s (`orders.pickup_wait_s`) el pasajero sube solo y queda marcado como recogida tarde (para HU-58). Al llegar al destino aparece "Dejar a ..." con el pago, que se cierra solo a los 4 s. Los duelos cuentan la llegada al VIP, no el toque. Un viaje esperando en el origen se guarda como ya recogido.

### 15 dic 2026 (HU-45 Garaje de colección)

- `CarCollection` (core/cars) y autoload `Collection` (`[collection]`): 12 carros en dos colecciones. "Taxis de trabajo" (los 4 de la agencia, el taxi propio y la van de la flotilla; premio $2.000 + 10 lingotes) y "Clásicos" (uno por cada duelo de capítulo, uno por 5 retos cumplidos y el taxi dorado al ganar la ciudad; premio $10.000 + 40 lingotes). Cada colección paga una sola vez. Se abre desde el Perfil; los carros bloqueados dicen cómo se ganan. Las partidas viejas reciben al cargar lo que ya habían ganado. Guardado en la sección opcional `collection`.

### 15 dic 2026 (HU-44 Capítulo 4 "La empresa")

- Capítulo 4 en `data/story/chapters.json` (desde el nivel 30): nace Rivas Movilidad; la denuncia de Salgado congela la sede (acción `hq_freeze`: no se puede mejorar) y cuesta 10 % del dinero; la abogada Inés Duarte y los vecinos la liberan (`hq_unfreeze`, premio $6.000 + 12 lingotes). La sede congelada se guarda en `company.hq_frozen`. Duelo nuevo `tender` (`TenderDuel` en core/story y autoload `Tender`, pesos en `[tender]`): licitación del aeropuerto durante un día de juego; al cerrar, la alcaldía suma viajes (1 punto), barrios (5) y reputación (0,2) de cada empresa (Salgado cuenta con reputación 60). Premio $15.000 + 30 lingotes.

### 15 dic 2026 (HU-43 Capítulo 3 "La flotilla")

- Capítulo 3 en `data/story/chapters.json` (desde el nivel 15): los primeros conductores, Salgado se lleva a los dos mejores (acción `poach_best`, siempre deja al menos uno) y Valeria convence a {name} de seguir. Duelo nuevo `retention` (`RetentionDuel` en core/story y autoload `Retention`, valores en `[retention]`): durante un día de juego, cada 90 s Salgado le ofrece más a un conductor; tocando el aviso del duelo se iguala la oferta (3 h de salario) en 25 s o el conductor se va. Se pierde si se van más de 1. Premio $8.000 + 25 lingotes. Como los otros duelos, uno a medias no se guarda.

### 15 dic 2026 (HU-42 Trampas de Salgado)

- `RivalTrick` (core/rival) y autoload `Tricks` (`[tricks]`): desde la etapa 2, al cerrar cada día de juego hay 35 % de que llegue el rumor de una trampa de Salgado (noticiero, aviso y fila en el panel Rival). Al día siguiente cae salvo que se pague la defensa: reseñas falsas (-6 de reputación, nunca más del 20 % de la que hay; defensa publicidad $800), robo de un conductor de la flotilla (nunca el chofer; defensa bono de lealtad = 4 h de salario por conductor) y denuncia (cierra un negocio 2 días sin ganancias; defensa abogado $2.500). Si Salgado está fuera de la ciudad no hay trampas. Guardado en la sección opcional `tricks`.

### 15 dic 2026 (HU-41 Familia)

- `FamilyRules` (core/family) y autoload `Family` (`[family]`): pantalla "Familia" desde el Perfil con doña Rosa, Valeria y el primo Toño, cada uno con su frase y su bono. Doña Rosa se visita una vez por día de juego y da +25 % de experiencia por 3 minutos de juego; Valeria lleva las cuentas y baja los salarios de los conductores 5 %; Toño repara 20 % más barato mientras no haya taller mecánico propio. Guardado en la sección opcional `family`.

### 15 dic 2026 (HU-40 Propiedades para arrendar)

- `RentalSpec` y `RentalProperty` (core/housing) y autoload `Rentals` (`[properties]`): tres propiedades en el mapa (loft en Juárez $25.000, casa en Condesa $60.000, edificio en Roma $200.000) que se compran para arrendar. El arriendo entra cada día de juego. Con administrador los servicios y su sueldo (10 % del arriendo) se pagan solos; sin él se pagan a mano y, con más de 2 días sin pagar, la propiedad pierde 3 % de valor por día. Eventos de inquilinos (25 % por día): no paga (esperar o buscar otro), daño (reparar 5 % del valor o perder 8 %), renovar (igual o subir 10 % con riesgo de que se vaya). Se vende al 80 % del valor, +25 % si el barrio es del jugador. Panel desde Vivienda o tocando el edificio; guardado en la sección opcional `rentals`.

### 15 dic 2026 (HU-57 Vivienda con efectos y bolsa bloqueada)

- `HomeEffects` (core/housing) y autoload `HomeLife` (`[housing.effects]`): vivir a 4 cuadras o menos de la sede da +5 % de rendimiento a los conductores; vivir en un barrio propio da +1 de reputación por día de juego y en uno de un rival −1; con renta sin pagar la casa está descuidada (−1 de reputación al día y −10 % de experiencia). Nueva mejora de la casa "Oficina en casa" (+3 % de rendimiento de conductores por nivel, después del taller). El panel de vivienda muestra los efectos. Botón "Bolsa 🔒" en la sede: "Domina 2 ciudades para salir a bolsa" (`[stocks.cities_needed]`).

### 15 dic 2026 (HU-61 Los rivales compran negocios)

- Autoload `RivalShops` y `RivalShopRules` (core/rival): al cerrar cada día de juego, cada empresa rival en la calle y no vencida compra, con probabilidad `[rival.shop_buy_chance]` (35 %), un negocio libre ya abierto. En el mapa se ve del color de su empresa con el precio para quitárselo; el jugador no lo puede comprar normal, pero se lo quita por 1,5 veces el precio (`[rival.shop_takeover_factor]`). Al comprar la empresa rival (HU-56) sus negocios pasan al jugador. Noticia cuando un rival compra. Se guarda en `hegemony.shops`.

### 15 dic 2026 (HU-56 Vencer y comprar rivales)

- `RivalStanding` (core/rival) y autoload `Hegemony`: al cerrar cada día de juego, una empresa rival que ya está en la calle y no controla ningún barrio suma un día; con `[rival.defeat_days]` (3) queda vencida y saca sus taxis de la calle. Las vencidas que venden (Halcón y Del Valle; Salgado no vende) se compran desde el panel de rivales por $50.000 + $15.000 por taxi: sus taxis llegan como carros a la flotilla (hasta el cupo de la sede) y sus barrios pasan al jugador. Dominar todos los barrios gana la ciudad (una vez, con noticia y aviso). Se guarda en la sección opcional `hegemony`.
- jhonnatan pidió que los rivales también compren negocios del mapa: HU-61 (issue 149) en el sprint 16.

### 15 dic 2026 (HU-55 Más rivales)

- `RivalCompany` (core/rival): las empresas rivales salen de `[rival.companies]`: Grupo Salgado (agresivo, morado), Transportes Halcón (conservador, naranja, llega en la etapa 2) y Taxis del Valle (equilibrado, verde azulado, llega en la etapa 3), cada una con su base y sus taxis por etapa. `ZoneBoard` y `RivalScore` cuentan a cada empresa; el marcador compara contra el rival que más lleva. Taxis y rutas del color de su empresa; panel "Empresas rivales" con estilo, taxis, viajes y barrios de cada una; noticias y barrios con el nombre de la empresa. El guardado agrega `more_rivals` (barrios) y `companies` (marcador), opcionales: los guardados viejos cargan. Salgado pasa a llamarse "salgado" en la carrera por pasajeros.
- jhonnatan pidió 3 mejoras más (calificación del servicio, recoger y dejar al pasajero, noticias de tráfico, orden público y bolsa): HU-58 a HU-60 en el sprint 19.

### 15 dic 2026 (HU-54 Conductor para mi taxi)

- `ChauffeurRules` (core/fleet) y autoload `Chauffeur`: desde la etapa "Dueño de flotilla" y con 3 conductores (`[chauffeur]`), en el panel de la flotilla se le da el taxi del jugador a un conductor (primero el que espera en el garaje; si no, el de más nivel; su carro queda libre para contratar a otro). Mientras tanto el jugador no maneja ni acepta pedidos y el conductor trabaja como los de la flotilla. "Volver a manejar" lo devuelve a un carro libre o, si no hay, lo deja esperando en el garaje sin trabajar ni cobrar hasta que haya carro. Se guarda en cada conductor (`seat`), sin cambiar la versión del guardado.

### 15 dic 2026 (HU-53 Mantenimiento por taxi)

- `CarMaintenance` (core/fleet) y autoload `Maintenance`: el taxi de cada conductor tiene motor, llantas y frenos que se gastan con cada viaje (`[fleet_maintenance]`). Motor y llantas gastados lo hacen más lento (hasta −30 % y −15 %); los frenos gastados y cualquier pieza del todo gastada suben el riesgo de daño. Un taxi dañado no trabaja (el conductor cobra) hasta repararlo ($500). Offline las piezas se gastan pero no se daña. "Taller de la flotilla" en la sede: estado, reparar y cambiar piezas (el taller propio abarata y gasta menos). Se guarda dentro de cada conductor.

### 15 dic 2026 (HU-52 Candidatos a conductor)

- `DriverTiers`, `DriverProfile` y `CandidatePool` (core/fleet) y autoload `Recruiting`: cada día de juego llegan 4 candidatos con nombre y nivel (novato 50 %, con experiencia 35 %, experto 15 %). Novato: rinde −15 puntos, −10 % de velocidad, 60 % del salario; experto: +15 puntos, +15 %, 160 %. Con 30 viajes el novato sube a "con experiencia" y con 80 más a experto, y pide más salario (aviso y titular). El conductor guarda nombre, nivel y viajes (los guardados viejos traen conductores con experiencia). En Flotilla, "Ver candidatos a conductor" muestra la lista para elegir.

### 15 dic 2026 (HU-51 Más negocios)

- Cinco negocios grandes con edificio en el mapa: radio ($80.000, sube la reputación) en Condesa, noticiero ($120.000, noticias a favor el 50 % de las veces que toca relleno) en Centro, centro logístico ($150.000, pedidos −15 % de espera y conductores +10 %) en Doctores, todos desde la etapa 4 (nivel 30); canal de TV ($200.000, reputación y pedidos −10 %) en Juárez y tecnológica ($300.000, $600/min, subir de nivel ×1,3) en Polanco desde la etapa 5 (nivel 50). `ShopSpec.effects` (varios efectos por negocio). Sprint 14 terminado.

### 15 dic 2026 (HU-50 Gestión de cada negocio)

- Autoload `ShopStaff` (gerentes pasan de `Shops` aquí) con empleados: cada uno suma `[businesses.employee_bonus]` (25 %) al ingreso, hasta `[businesses.max_employees]` (5), y cobra `employee_salary` por hora (8 × el ingreso por minuto del negocio). Insumos = `[businesses.supplies_ratio]` (20 %) del ingreso. `ShopRules.ledger` y `ShopLedger` (ingreso, insumos, empleados, gerente, ganancia). Los negocios ahora pagan la ganancia (el gerente cobra también jugando; si hay pérdida se descuenta). El botón "Gestionar" muestra las cuentas por día de juego, contratar/despedir empleado y gerentes. La sede muestra la ganancia de los negocios.

### 15 dic 2026 (HU-49 Sede de la empresa)

- Autoload `Headquarters` y `HeadquartersRules` (core/company): la sede sale en el mapa al contratar el primer conductor y sube de garaje a oficina, edificio y torre (`[headquarters.levels]`: precio, nivel del jugador, conductores y cupos de carros 5/8/12/20). `Fleet.max_cars()` sale de la sede (se quitó `[fleet.max_cars]`). Mejoras de la empresa con `min_hq` (capacitación y salarios piden oficina; la central, edificio) y `UpgradeTree.Check.NEEDS_HQ`. Tocar la sede abre `HeadquartersPanel`: cupos, ingresos de negocios y barrios, salarios, subir de nivel y accesos a Flotilla y Mejoras de la empresa. Guardado v19 (`company.hq`).

### 15 dic 2026 (HU-48 Negocios en el mapa)

- `ShopsLayer`: un edificio por negocio en una manzana de su barrio (esquina `node` de cada negocio en `[businesses.shops]`, panadería en `[businesses.bakery_node]`, Roma). Sin comprar: gris con candado y precio, o el nivel que pide; comprados: su color y su nivel. Tocar un edificio abre el panel de Negocios solo con ese negocio y sus gerentes (`BusinessPanel.open_shop`), con botón "Ver todos los negocios". Sprint 13 terminado.

### 15 dic 2026 (HU-47 Pasajero en disputa)

- Ir por un pedido ya no lo quita del tablero: lo marca a nombre de la empresa (`OrderBoard.claim`) y lo recoge quien llega primero (`Orders.take`, `DriverAgent` con `race_mode`). El que pierde queda libre en esa esquina, sin bajar la reputación (aviso "Otra empresa llegó primero"). Anillo rojo "¡En disputa!" en el pasajero, titulares en el noticiero y el aviso del rival ahora dice que "va por un pasajero". Un pedido marcado dura además su tiempo límite. Los pasajeros especiales siguen saliendo del tablero al aceptarlos. 633 pruebas.

### 15 dic 2026 (HU-46 Rutas visibles)

- `FleetRoutesLayer` dibuja lo que le falta de ruta a cada taxi de la flotilla (azul) y de Grupo Salgado (morado), con un círculo donde recogen (hasta recoger) y un cuadrado en el destino. Botón "Rutas" (encendido por omisión) para mostrarlas u ocultarlas. `RouteWalker.remaining_points`.

### 15 dic 2026 (HU-39 Negocios de ciudad y backlog de las mejoras)

- Taller mecánico ($25.000, reparaciones y desgaste −25 %) y gasolinera ($40.000, gasolina −20 % para el jugador y sus conductores) desde la etapa 3 (nivel 15); restaurante ($60.000, $150/min) desde la etapa 4 (nivel 30). `ShopCatalog.effect` con tope `[businesses.max_effect]`; `Shops.effect()`. Dos gerentes más (Lupita y Don Ramón). Sprint 12 terminado. 623 pruebas.
- Backlog: épicas E3-6 a E3-9 y historias HU-46 a HU-57 con las mejoras de jhonnatan; issues 123 a 134.

### 15 dic 2026 (HU-38 Gerentes y mejoras de jhonnatan)

- Gerentes en `[businesses.managers]`: Doña Chela (rinde 90 %, $120/h, contratar $2.000), Beto (70 %, $60/h, $800) y Kevin (50 %, $30/h, $300). `ManagerSpec` en `core/business/`; un gerente por negocio. Con gerente el negocio produce offline (ingreso × habilidad − salario, con el tope de horas offline); la ventana "Mientras no estabas" lo muestra aparte. `EventBus.offline_earned` ahora trae `shops`. Valores propuestos por Claude, sin confirmar. 621 pruebas.
- jhonnatan mandó 17 mejoras (mapa con rutas de flotilla y rivales, sede de la empresa, negocios en el mapa, elegir conductores, mantenimiento por taxi, más rivales, vivienda con efectos, bolsa bloqueada) y eligió meterlas dentro de la fase 3, después del sprint 12.

### 15 dic 2026 (HU-37 Negocios de barrio)

- Catálogo `[businesses.shops]`: frutería ($3.000, $15/min), floristería ($6.000, $25/min) y tortillería ($12.000, $45/min), se abren en la etapa 2 (nivel 5). `ShopSpec`, `ShopRules` y `ShopCatalog` en `core/business/`; autoload `Shops`. Ingreso = base × nivel, × 2 en los niveles 10, 25, 50 y 100; subir de nivel cuesta base × 1,15^(nivel-1). Precio bajo (× 0,8, +1 reputación al cobrar), normal o alto (× 1,25, −1 reputación). Botón "Negocios" (sobre Barrios) con la panadería de Valeria y los negocios. Guardado v18. Valores propuestos por Claude, sin confirmar. 617 pruebas.

### 15 dic 2026 (HU-36 Central de despacho)

- Nueva mejora de la empresa "Central de despacho" ($8.000, pide el convenio de salarios y nivel 30, etapa 4): `UpgradeTrack.min_level` y `UpgradeTree.Check.NEEDS_LEVEL`. `DispatchCenter` en `core/fleet/` pone los pedidos en un `MinHeap` (pago por cuadra y, entre parecidos, el que vence antes con `[dispatch.urgency_weight]`) y le da a cada uno el conductor libre más cercano que alcance a llevarlo a tiempo (distancia en la cuadrícula). Con central los conductores no eligen solos (`DriverAgent.dispatched`) y rinden 15 % más (el paso de la rama). Prueba de rendimiento: 200 pedidos a 5 conductores en menos de 2 ms. Sprint 11 terminado. 606 pruebas.

### 15 dic 2026 (HU-35 Dominio por zonas)

- `ZoneBoard` en `core/zones/`: viajes del jugador (y sus conductores) y del Grupo Salgado por barrio en los últimos `[zones.window_days]` 3 días de juego (un casillero por día); quien tiene más controla el barrio, con empate se queda el dueño anterior. Autoload `Zones`: cuenta cada viaje en el barrio donde termina (señal nueva `rival_delivered`), paga `[zones.income_per_minute]` $20 por minuto de juego por barrio propio (cada 60 s) y la panadería gana × `[zones.bakery_bonus]` 1,5 si Roma es tuya. El botón Barrios abre un panel con el dueño, el marcador y los viajes que faltan; "Ver en el mapa" pinta los barrios. El noticiero avisa al ganar o perder un barrio. Guardado v17. Valores propuestos por Claude, sin confirmar. 597 pruebas.

### 15 dic 2026 (HU-34 Barrios de la ciudad)

- `data/city/districts.json` divide el mapa en 6 barrios de Ciudad de México (Polanco, Juárez, Condesa, Roma, Doctores y Centro), cada uno un rectángulo de esquinas con color. `District` y `DistrictMap` en `core/map/` (la prueba revisa que cada esquina tenga un solo barrio). `World.district_of_node`. El botón "Barrios" (abajo a la derecha) pinta los barrios con su nombre; el detalle del pedido dice "De A14 (Doctores) a E16 (Doctores)". Nombres y reparto propuestos por Claude, sin confirmar.

### 15 dic 2026 (Fase 2 probada y fase 3 refinada)

- jhonnatan pasó las 13 pruebas manuales de la fase 2 en el celular (recompensa diaria, noticiero, rival, clima, retos, pasajeros, capítulos 1 y 2, duelos, mejoras de la empresa, panadería y guerra de precios).
- La hermana se llama Valeria, como en el documento de diseño v4 (antes los textos decían Lucía por error).
- Fase 3 refinada en `docs/backlog.md`: 12 historias en 4 sprints (11 a 14), issues en GitHub con el hito "Fase 3 - Empresa".

### 15 dic 2026 (HU-33 Duelo del capítulo 2)

- `DuelSpec` ahora tiene tipo (`vip_race` o `price_war`) y días de duración; `PriceWar` en `core/story/` y autoload `PriceWars`. El capítulo 2 termina con una guerra de precios 3 viajes después de la reapertura: dura 2 días de juego (20 min activos); los pedidos pagan × `[price_war.pay_factor]` 0,8 y salen × 0,7 más seguido; cuentan los viajes del jugador y sus conductores contra los del Grupo Salgado. Gana con más viajes: $5.000 + 20 lingotes; si pierde, revancha a los 3 viajes. El aviso morado muestra el marcador y el tiempo. Una guerra a medias no se guarda (se repite). Sprint 10 y fase 2 terminados. 581 pruebas.

### 15 dic 2026 (HU-32 Capítulo 2)

- Capítulo 2 "Mi propio carro" desde el nivel 5 en `data/story/chapters.json`: la hermana Valeria abre la panadería con {name} (deja `[bakery.income_per_minute]` $30 por minuto de juego activo, pagado cada 60 s), el incendio a los 6 viajes (pierde 15 % del dinero y cierra) y la elección: seguro ($800 ya) o préstamo (la mitad de lo que deja va al banco hasta pagar $1.500). La historia espera la elección; 5 viajes después, la reapertura: $1.000 + 8 lingotes. `ChapterBeat.action`, `BakeryRules` en `core/business/`, autoload `Business`, panel de elección que no se cierra sin elegir. Arreglo: el diálogo de pasajeros salía estirado (ancho mínimo en las etiquetas). Guardado v16. 572 pruebas.

### 15 dic 2026 (HU-31 Mejoras de la empresa)

- `UpgradeTrack` suma tres tipos: `dispatch`, `driver_speed` y `salary`. Árbol `[upgrades.company]` con requisito padre: central de radio ($1.500, pedidos 10 % más seguido por nivel) → capacitación de conductores ($2.000, 10 % más rápidos) → convenio de salarios ($2.500, 10 % menos); 3 niveles cada una. Se abre al contratar el primer conductor; botón en el panel de la flotilla. Base `UpgradeShop` (managers/) que usan `Workshop` y el autoload nuevo `Company`; `UpgradePanel` sirve para los dos. Weather suma la central a las condiciones del tablero y Fleet aplica velocidad y salario también a los conductores que ya trabajan. Guardado v15. 559 pruebas; la simulación no cambia (taxi propio min 16,5, 1ª contratación min 35).

### 15 dic 2026 (HU-30 Duelo del capítulo 1)

- `DuelSpec` y `DuelRace` en `core/story/`; el capítulo 1 termina con un duelo (en `data/story/chapters.json`). 3 viajes después de la recuperación sale un pedido VIP (estrella dorada, paga × 3) y el taxi de Salgado sale por él: tarda lo que tardaría el jugador × `[duel.slack]` 1,4 más `[duel.accept_s]` 10 s (mínimo 20 s). Gana si lo recoge antes y lo deja a tiempo: $2.500 + 15 lingotes y viñetas de la victoria; si pierde, revancha a los 3 viajes. Autoload `Duels` (cuenta con los ticks del juego, así la pausa no cuenta), aviso morado arriba del noticiero con la cuenta atrás, `Trips.cancel_active_trip()`. Sprint 9 terminado. 550 pruebas.

### 15 dic 2026 (HU-29 Capítulo 1)

- `ChapterBeat`, `Chapter` y `ChapterBook` en `core/story/` leen `data/story/chapters.json`. Capítulo 1 "El taxi alquilado" desde el nivel 3: presentación (los hombres de Salgado), la caída a los 5 viajes (le roban el taxi; pierde el 20 % del dinero, nunca más de `[story.max_loss_fraction]` 30 %) y cómo se levanta a los 4 viajes más (un cliente agradecido encuentra el taxi: $600 + 5 lingotes). Autoload `Chapters`; la pantalla del prólogo ahora también muestra los momentos de los capítulos con su título. Guardado v14. Textos propuestos por Claude. 538 pruebas.

### 15 dic 2026 (HU-28 Pasajeros recurrentes)

- `Order` ahora puede ser especial (`passenger_id`, `story_step`); `PassengerStory` y `PassengerBook` en `core/story/` leen `data/story/passengers.json`: Aurelio (desde nivel 2) y Camila (desde nivel 4), 3 viajes cada uno con su frase y premio. Autoload `Passengers`: cada `[passengers.trips_between]` 6 viajes sale el siguiente viaje especial (estrella dorada en el mapa, paga × 1,5, dura × 2); el rival y los conductores no lo toman. Al terminarlo sale un diálogo con la frase y el premio. Guardado v13: los campos de progresión pasan a `ProgressionSnapshot` (y `SaveFields`) para que `GameSnapshot` no pase de 400 líneas. Arreglo: el noticiero reinicia líder y hora pico al empezar. Textos de los pasajeros propuestos por Claude. 523 pruebas.

### 15 dic 2026 (HU-27 Noticiero)

- `Headline` y `NewsFeed` en `core/news/`: noticias del juego primero y en orden, sin repetir, con tope; si no hay, titular de relleno al azar sin repetir el último. Autoload `News` convierte en titulares la lluvia que viene, la hora pico, quién va ganando el día contra Salgado, los títulos nuevos, el taxi propio, carros, conductores y casa comprada. Cinta "NOTICIAS" abajo de la pantalla que corre a `[news.scroll_speed]`. Textos de relleno propuestos por Claude. Sprint 8 terminado. 508 pruebas.

### 15 dic 2026 (HU-26 Retos diarios)

- `ChallengeSpec`, `Challenge` y `ChallengeCatalog` en `core/challenges/`: 6 tipos (viajes, viajes con lluvia, a tiempo, ganar dinero, ventaja sobre Salgado, viajes de conductores), 3 por día elegidos con la semilla del día; sin conductores no sale el reto de conductores; la meta de dinero y los premios crecen con la etapa. Autoload `Challenges` escucha viajes, pagos, conductores y el marcador del rival; se cobran en el panel "Hoy" con `Rewards.grant`. Aviso al cumplir uno y (!) en el botón. Guardado versión 12. 498 pruebas.

### 15 dic 2026 (HU-25 Recompensa diaria)

- `Calendar`, `DailyStreak`, `Reward` y `DailyRewardTable` en `core/rewards/`. El reloj da la zona horaria (`GameClock.utc_offset_s`) para que el día cambie a la medianoche del jugador. Autoload `Rewards` con la racha y los lingotes (segunda moneda, solo se gana). Panel "Hoy" con los 7 días, botón "Hoy (!)" en la barra superior; se abre solo al entrar si hay premio. Si el reloj retrocede no se entrega nada. Guardado versión 11. 481 pruebas.

### 15 dic 2026 (HU-24 Lluvia y hora pico)

- `WeatherRules` y `WeatherState` en `core/weather/`: hora del día desde el tiempo de juego, aguacero por día con semilla y aviso, hora pico de 7 a 9 y de 17 a 19 solo en las avenidas (columna 4 y fila 8). `CityGraph.apply_street_factors` cambia los pesos desde el original; `OrderConditions` en el tablero (con lluvia: pedidos cada 0,7 del intervalo, pago y tiempo × 1,3). Autoload `Weather`, el día empieza a las 10:00; Fleet y Rivals olvidan sus rutas al cambiar el clima. Hora y clima en la barra de nivel, lluvia con partículas de CPU y tono oscuro, avenidas en rojo en hora pico, aviso antes de llover. Guardado versión 10 con el tiempo de juego (el clima se calcula, no se guarda). Simulación: taxi propio minuto 16,5, primera contratación minuto 35,0, 67 de 900 minutos con lluvia. 464 pruebas.

### 15 dic 2026 (HU-23 Grupo Salgado en la calle)

- Fase 2 refinada en `docs/backlog.md` (HU-23 a HU-33, sprints 7 a 10, issues 83 a 93). `RivalPersonality`, `RivalScore` y `RivalRules` en `core/rival/`; `DriverAgent.order_filter`; `MapPaths` compartido con Fleet. Autoload `Rivals`: taxis morados de Grupo Salgado (1, 1, 2, 2, 3, 3 por etapa) que salen después del prólogo, solo miran pedidos con 8 s en el tablero, avisan al llevarse uno y llevan el marcador del día (día de juego de 10 min). Botón y panel "Rival". Guardado versión 9. La simulación incluye al rival: taxi propio minuto 17,1 y primera contratación minuto 37,8 (meta 25 a 40); Salgado hace 511 viajes en 30 días. 440 pruebas.

### 15 dic 2026 (pruebas del sprint 6)

- Sprint 6 instalado en el celular (commit 593016b) sin errores. Pasaron las pruebas: el prólogo sale después del nombre, tocar avanza, Saltar cierra, "Ver la historia" lo repite y al cerrar y abrir ya no vuelve a salir. El juego se desinstaló dos veces del celular entre instalaciones, sin explicación todavía.

### 15 dic 2026 (arreglo del prólogo al cargar)

- Al instalar el sprint 6, el prólogo salía con una partida que ya lo tenía visto: al cargar, el nombre se avisaba antes de leer la marca. Ahora `SaveGame.apply` carga la marca de Story antes del nombre, y una prueba lo vigila.

### 15 dic 2026 (HU-09 Prólogo)

- `StoryPanel` y `StorySequence` en `core/story/`: viñetas desde `data/story/prologue.json`, tope `[story.prologue_max_panels]` 8 y avance. Autoload `Story` con la marca de visto (guardado versión 8). `PrologueScreen`: tocar avanza, Saltar termina, la última viñeta tiene "¡A trabajar!"; los textos pueden llevar {name}. Sale después de elegir el nombre y antes de la agencia; "Ver la historia" en el perfil lo repite. Arreglo: el panel de vivienda ahora se cierra al abrir otro panel. 412 pruebas.

### 15 dic 2026 (pruebas del sprint 5)

- Sprint 5 instalado en el motorola edge 30 neo (commit 81fb99b), sin errores en logcat. Arrancó una partida nueva porque el juego se había desinstalado; jhonnatan siguió con ella. Pasaron las 11 pruebas: agencia al empezar, casita dorada, panel de vivienda, mudarse, vivienda real en el perfil, árbol de mejoras con tanque bloqueado, motor más rápido, segundo carro más caro, 2 conductores en el mapa, despedir a uno y guardado de todo.

### 15 dic 2026 (HU-21 Vivienda en el mapa)

- `HomeSpec` y `HomeCatalog` en `core/housing/`: viviendas con renta por día y precio, reglas para mudarse y comprar, y cobro de renta con deuda. `UpgradeTrack` suma los bonos XP y REPAIR para las mejoras de la casa. Autoload `Housing` (después de Garage): renta con los ticks de juego activo, mudarse, comprar, mejoras y bonos (Progress da más experiencia, Garage cobra menos por reparar). Casitas en el mapa (`HomesLayer`): dorada con marca donde vive, azul las propias, gris las demás. Panel "Tu vivienda" con el botón Casa en la barra. El perfil muestra la vivienda real. Guardado versión 7. La simulación paga la renta del cuarto: taxi propio min 17,4 y primera contratación min 36,4 (día 2), dentro de la meta. 396 pruebas.

### 15 dic 2026 (HU-20 Mejoras del taxi propio)

- `UpgradeTrack` y `UpgradeTree` en `core/cars/`: ramas con niveles, requisito de otra rama, precio que sube con cada compra y copia del taxi con las mejoras aplicadas (`CarSpec.copy()`). Autoload `Workshop` (antes de Garage) vende los niveles; `Garage.current_spec()` aplica las mejoras al taxi propio, así velocidad, tanque, consumo y desgaste cambian en todo el juego. Panel "Mejoras del taxi" desde "Mi taxi". Guardado versión 6 (`car.upgrades`), con revisión de ramas y niveles. La simulación de balance todavía no compra mejoras. 369 pruebas.

### 15 dic 2026 (HU-22 Flotilla)

- Varios carros y conductores: `FleetRules` (precio que sube por carro, tope, carro libre), `DriverRecord` y `FleetDriver`. `Fleet` maneja una lista de conductores, cada uno con su contrato y su DriverAgent; comparten un `RouteCache` para que las ganancias offline sean más rápidas. Panel de flotilla con lista de conductores y botón "Despedir" por cada uno; el mapa dibuja todos los taxis de conductores. Guardado versión 5 (la flotilla vieja pasa a la lista). La simulación compra carros con una hora de salario de reserva: llega a 5 conductores el día 3 y el dinero crece unos $90.000 por día, sin sumideros todavía (HU-20 y HU-21 los agregan). 345 pruebas.

### 15 dic 2026 (pruebas del sprint 4 y precios nuevos)

- Al instalar el sprint 4 el juego quedó en pantalla oscura: en el PC, `project.godot` había perdido los autoloads nuevos (Garage, Offline, Lifecycle) antes de exportar. Se restauró con git y se reinstaló; ahora se revisa `git diff project.godot` antes de cada exportación.
- jhonnatan corrió las pruebas del sprint 4: comprar taxi propio, desgaste y reparación, celebración, pausa con viaje, "Mientras no estabas" y vertical pasan.
- Pidió subir los precios y poder tener varios carros y conductores. Decidió: taxi propio $2.000, segundo carro $2.500, meta de primera contratación 25 a 40 min (la simulación da 35,4, en el día 2) y HU-22 Flotilla en el sprint 5; el prólogo pasa al sprint 6. La barra de nivel pasa a dos filas para que la experiencia no quede angosta.

### 15 dic 2026 (HU-19 Comprar el taxi propio)

- `Garage.buy_own_taxi()`: con `[own_taxi.cost]` se compra el taxi propio (mismos datos que el Compacto, sin renta), se devuelve el alquilado y hay celebración. Sin taxi propio no se puede comprar el segundo carro. La simulación de balance ahora paga la entrada y la renta del Compacto, repara al pasar el umbral y compra el taxi propio antes del segundo carro. Para mantener la meta se proponen `own_taxi.cost` 1.200 y `fleet.second_car_cost` 1.300 (antes 2.500): taxi propio en el minuto 9,9 y primera contratación en el 20,5 (meta 10 a 25).

### 15 dic 2026 (HU-18 Alquilar el primer taxi)

- `CarSpec`, `CarCatalog` y `RentCharge` en `core/cars/`; `Garage` ahora maneja el modelo del taxi, la entrada y la renta por minuto de juego activo (lo que no alcanza queda como deuda y se paga solo). Agencia de alquiler con 4 taxis en `[rental.cars]` (Compacto, Sedán, Familiar, Ejecutivo): con los $50 iniciales solo alcanza el Compacto (entrada $30, $10/min, la renta del modelo económico). Velocidad, tanque, consumo y desgaste salen del taxi actual. La agencia se abre después del nombre y desde "Mi taxi". Guardado versión 4; las partidas viejas quedan con el Compacto. Se quitó la sección `rent` de config (pasó a `rental`). La simulación de balance cobra la renta desde HU-19.

### 15 dic 2026 (HU-07 Desgaste y reparación)

- `WearRules` en `core/cars/`, gestor `Garage` y panel "Mi taxi" (botón Taxi en la barra de nivel). Cada viaje suma `[wear.per_trip]` 0,02; pasado `[wear.risk_threshold]` 0,7 hay `[wear.breakdown_chance]` 15 % de avería al aceptar, que ocurre al recoger al pasajero: el viaje se pierde y el taxi no anda hasta repararlo. Reparar cuesta `[wear.repair_cost]` 120 × desgaste (84 en el umbral). Sin dinero, reparación de emergencia gratis que deja el desgaste en el umbral. Aviso en el detalle del pedido. Guardado versión 3 con el desgaste. El conductor no gasta su carro todavía; la simulación de balance aún no cobra reparaciones (se ajusta en HU-19).

### 15 dic 2026 (HU-17 Pausa y ciclo de vida)

- Gestor `Lifecycle`: al pasar a segundo plano pausa el árbol (SaveGame ya guardaba); al volver reanuda, corre el límite del viaje en curso con `Trip.pause_for` (antes una llamada hacía llegar tarde) y paga ganancias offline si pasó más de 60 s. Prueba de que el juego sigue en vertical.
- Backlog: HU-18 Alquilar el primer taxi y HU-19 Comprar el taxi propio en el sprint 4; HU-20 Mejoras del taxi propio, HU-21 Vivienda en el mapa y HU-09 Prólogo en el sprint 5. Issues 66 a 69.

### 15 dic 2026 (HU-12 Ganancias offline)

- `OfflinePeriod` en `core/offline/` (tiempo pagable, tope de horas, hora que retrocede), gestor `Offline` y `Fleet.work_offline`, que corre al conductor con las mismas reglas que el juego activo en pasos de `[economy.offline_step_s]` 1 s con su propio tablero de pedidos. Al cargar la partida se paga el tiempo desde el guardado y sale la ventana "Mientras no estabas". Prueba: 1 h offline da lo mismo que 1 h en ticks de 0,1 s con margen menor al 5 %. Valor nuevo propuesto: `economy.offline_min_seconds` 60.
- jhonnatan pidió al empezar alquilar un taxi de una gama y luego comprar el propio, con desgaste, mejoras y vivienda en el mapa. Decidió: taxis en el sprint 4 y mejoras y vivienda en el sprint 5.

### 15 dic 2026 (ropa por título)

- jhonnatan aprobó los títulos en los niveles 1, 5, 15, 30, 50 y 80 y pidió que la ropa cambie en cada título. `Progress.look()` ahora es la etapa y el avatar de relleno tiene 6 trajes (gorra y camiseta, camisa y corbata, chaleco amarillo de flotilla, traje azul, traje negro con sombrero, levita vino con sombrero de copa). Se quitó `xp.second_look_level` de `config/balance.json`.

### 15 dic 2026 (pruebas manuales del sprint 3)

- jhonnatan corrió las pruebas del sprint 3 en el motorola edge 30 neo y todo pasa: la barra de nivel avanza y sale confeti; el perfil muestra los datos; al cerrar y abrir se conservan dinero, nivel y nombre; se compra el segundo carro con $2.500; la celebración del primer conductor sale y el conductor gana dinero; al despedirlo desaparece; el inglés se mantiene al reabrir. PM-06 sin dinero sigue sin probar (siempre tuvo dinero). En sus capturas se veían dos paneles abiertos a la vez: ahora abrir uno cierra los otros.

### 15 dic 2026 (sprint 3)

- HU-15 Simulación de balance: `BalanceSim`, `DriverAgent`, `RouteCache` y `BalanceReport` en `sim/`; el conductor contratado (gestor `Fleet`) ahora usa el mismo `DriverAgent` que el bot. El bot juega 30 días (2 sesiones de 15 min al día, semilla fija) en unos 45 s. Resultado con los valores actuales: primera contratación en el minuto 18,9 de juego activo (meta 10 a 25), el conductor deja unos $28K por día y nunca renuncia. Ojo: el dinero solo crece porque todavía no hay en qué gastarlo después del conductor (negocios en el sprint 4). La prueba `test/balance/` falla si la meta se rompe; el CI corre los 30 días y pone el resumen en la página del job. Resumen en `docs/balance/simulacion-30-dias.md`.
- HU-14 Idiomas: `LanguageRules` en `core/i18n/` (idioma elegido, o el del celular, o inglés), gestor `Settings` (guarda el idioma en `user://settings.json`), botón y panel "Ajustes". Al cambiar de idioma la pantalla se vuelve a armar con los textos nuevos sin reiniciar ni perder la partida. Prueba de arquitectura que busca textos visibles escritos en `scenes/` y `core/`, revisa que cada llave tenga es y en, y que el formato corto de números sea igual en los dos idiomas.
- HU-11 Primer conductor: `DriverBrain`, `DriverPick`, `DriverJob`, `DriverContract` y `PayrollResult` en `core/fleet/`; gestor `Fleet` (segundo carro, contratar, despedir, trabajo y salario en cada tick); taxi azul del conductor en el mapa, panel "Flotilla", celebración del primer conductor y avisos de salario. El guardado pasa a la versión 2 (agrega la flotilla) con su migración real. Arreglo: el dinero ya no se muestra $149 cuando son $150 (redondeo de una resta). Valor nuevo: `driver.decision_s` 5 (del modelo económico) y `driver.grace_hours` 1 (del backlog).
- HU-13 Guardar y cargar: `SaveCodec` (JSON con firma HMAC-SHA256), `SaveMigrator`, `GameSnapshot`, `SaveSanity` y `SaveLimits` en `core/save/`; servicio `SaveStorage` (archivo real en `user://` y uno falso en memoria); gestor `SaveGame` que guarda cada `[save.autosave_s]` 30 s, al ir a segundo plano y al salir, con archivo temporal y dos respaldos. Si el guardado está dañado se carga el respaldo y se avisa; si ninguno sirve se ofrece empezar de nuevo. El viaje en curso se recupera y el taxi sigue su camino. Archivo de referencia `test/fixtures/saves/save_v1.json` para las migraciones. Valores nuevos propuestos: `save.max_money_growth` 1000 y `save.money_growth_floor` 1000.
- HU-10 Evolución del personaje: `Leveling`, `LevelResult` y `Career` en `core/progress/`, gestor `Progress` (XP por viaje, nivel, etapa), barra de nivel arriba, panel de perfil (nombre, título, vivienda, carro y un avatar que cambia de ropa en la etapa 2) y celebración con confeti al subir de nivel. Valores nuevos propuestos: `career.stage_levels` [1, 5, 15, 30, 50, 80] y `xp.second_look_level` 5.
- Cámara que sigue al taxi mientras va en camino (`CameraLimits.follow_step`, suave e igual a cualquier FPS); si el jugador arrastra, deja de seguirlo `[camera.follow_pause_after_drag_s]` 3 s. La pantalla de nombre ahora se oculta también cuando el nombre llega por otro camino.

### 15 dic 2026 (pruebas manuales del sprint 2)

- jhonnatan corrió PM-01, PM-02, PM-05 y PM-06 en el motorola edge 30 neo y todo pasa: aparece "Mateo Rivas" y se puede cambiar; acepta tildes y ñ; pide mínimo 2 letras, no deja vacío y con más de 20 caracteres bloquea Continuar y muestra el motivo; el detalle del pedido muestra origen, destino, pago y los botones; al aceptar, el taxi recoge al pasajero y lo lleva al destino; con un viaje en curso solo queda activo Rechazar; la reputación sube al completar y baja un punto al rechazar; la gasolina baja al manejar; en la gasolinera se llena y se cobra; al llegar a 0 se pierde el viaje y aparece la grúa con costo. Falta confirmar que el botón de llenar se deshabilita sin dinero (cubierto por pruebas automáticas).

### 15 dic 2026 (sprint 2)

- HU-03 Aceptar o rechazar: `OrderQueue` (heap por pago y vencimiento; el tablero de pedidos lo usa), `Reputation`, `TripRules`, `Trip` y `TripPreview` en `core/`, gestor `Trips`, panel de detalle del pedido. Valores nuevos propuestos: `fuel.tank_liters` 6 y sección `reputation` (inicio 50, de 0 a 100, castigo por rechazo 1). Tocar una esquina sin pedido sigue moviendo el taxi libre; durante un viaje no. Fusionada (PR 51).
- HU-05 Cobrar y ganar reputación: `Fare` en `core/trips/`; `Trips` cobra al dejar al pasajero (completo a tiempo, 50 % tarde), sube o baja la reputación y avisa `trip_paid`; texto "+$68" que sube sobre el taxi. Fusionada (PR 52).
- HU-06 Gasolina: `FuelRules` en `core/vehicle/`, gestor `Economy` (dinero inicial, consumo por cuadra, gasolineras, grúa pagada o gratis cada 24 h), dos gasolineras en el barrio, indicador de gasolina y panel para llenar el tanque o pedir la grúa. Valores nuevos propuestos: `fuel.free_tow_cooldown_h` 24 (del backlog) y `fuel.tow_fuel_liters` 1,5 (la grúa deja un poco de gasolina para que nadie quede bloqueado sin dinero). Ahora la partida empieza con `[economy.start_money]` $50. Fusionada (PR 53).
- HU-08 Nombre del personaje: `NameRules` en `core/profile/`, gestor `Profile`, pantalla de nombre con "Mateo Rivas" sugerido y el motivo cuando el nombre no sirve. Los pedidos empiezan a llegar después de elegir nombre. Mientras no exista guardado (HU-13), la pantalla sale en cada arranque. El perfil y los diálogos (criterio 4) mostrarán el nombre cuando existan (HU-10 y HU-09); por ahora se ve en el saludo. Fusionada (PR 54).
- HU-16 Simulación por ticks: `TickAccumulator`, `EconomySim` e `IncomeSource` en `sim/`, gestor `Simulation` a 10 ticks por segundo. Todavía no hay fuentes de ingreso pasivo; las agregarán el conductor (HU-11) y los negocios. La prueba de capas ahora también vigila `sim/`.

### 15 dic 2026 (pruebas manuales del sprint 1)

- jhonnatan corrió PM-03 y PM-04 en el motorola edge 30 neo y todo pasa: carga en menos de 3 s; se ven calles, manzanas y el taxi centrado; arrastrar con un dedo y pellizcar con dos funciona sin zonas vacías; el zoom tiene tope mínimo y máximo; al tocar una esquina se dibuja la ruta y el taxi se mueve suave; el taxi respeta los sentidos; aparecen los pedidos con su bandera de destino; el anillo de tiempo se vacía y el pedido desaparece. No midió los FPS con un número (se vio fluido); queda repetir en el Moto G22.

### 15 dic 2026 (sprint 1)

- jhonnatan pidió arrancar el sprint 1 del MVP antes de la fecha planeada.
- HU-01 Ver la ciudad: barrio de 9 × 16 intersecciones en `data/maps/barrio_01.json` (calles de un sentido y avenidas más rápidas), `CityGraph`, `CityLayout` y `CameraLimits` en `core/`, autoloads `Config` y `World`, escena `scenes/city/` con arrastre y pellizco. 44 pruebas en verde. Falta PM-03 en el celular. Fusionada (PR 47).
- HU-04 Ruta más corta: `MinHeap`, `Dijkstra`, `Route` y `RouteWalker` en `core/`, gestor `Driving` (comando "ir a", avance por tiempo con `[taxi.seconds_per_unit]` 1,5 s por cuadra, como en el modelo económico). Tocar una esquina manda el taxi; la ruta se dibuja. 68 pruebas en verde, incluida la comparación contra fuerza bruta en 200 grafos. Fusionada (PR 48).
- HU-02 Recibir pedidos: `Order`, `OrderRules`, `OrderGenerator` y `OrderBoard` en `core/orders/`, gestor `Orders` con el reloj del juego, capa de pedidos en el mapa (pasajero con anillo de tiempo, pago y bandera de destino). Valores nuevos propuestos: `time_limit_base_s` 10 y `time_limit_per_unit_s` 2,5. 86 pruebas en verde.

### 15 dic 2026

- Definición técnica aprobada (Claude Doc). Respuestas de jhonnatan: Windows 11, Moto G22, repositorio privado, Supabase, regla de pruebas por función pública, orientación vertical, lista del ciclo de vida aceptada.
- Proyecto creado en `Documentos\lord-empire` y subido a GitHub (`blackmouthriver/lord-empire`).
- PR 1: el script de pruebas perdió el permiso de ejecución al subirse desde Windows; el CI lo llama con bash. Fusionado.
- Backlog creado (`docs/backlog.md`) con F0-01 a F0-06 y HU-01 a HU-17; issues y milestones en GitHub.
- jhonnatan autorizó a Claude a fusionar sus PR con CI en verde.
- PR 42: 13 skills de GodotPrompter v1.18.1 (MIT) + 5 propias en `.claude/skills/`. Fusionado.
- PR 43: prueba de rendimiento del Moto G22 (`spikes/rendimiento/`), botón solo en debug. Fusionado.
- Modelo económico v1: primera contratación en el minuto 22, nivel 5 en 25 min, segundo carro se paga en 0,6 h, salario 37 % del bruto. Valores iniciales en `config/balance.json` (PR 44).
- Godot 4.8 instalado en la PC de jhonnatan; preset Android en el repo (PR 45). APK debug instalado en un motorola edge 30 neo: la prueba de rendimiento pasa (90 FPS en todas las fases, tope de pantalla; Dijkstra < 1 ms). Resultados en `spikes/rendimiento/resultados.md`.

### 14 dic 2026

- Diseño v4 y plan del MVP aprobados.
