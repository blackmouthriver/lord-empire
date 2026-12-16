# ADR 0007: Mapas de ciudades con calles reales de OpenStreetMap

Fecha: 16 dic 2026. Estado: aceptada (jhonnatan eligió "Calles reales de OpenStreetMap").

## Contexto

El mapa era una cuadrícula de 9 × 16 cruces. Aunque se movieron los cruces (PR 190), jhonnatan dijo que seguía viéndose "cuadrado y distorsionado" y que no parecía una ciudad. Además vendrán Miami, Bogotá y Berlín, y cada una debe verse como la ciudad real.

## Decisión

- Cada ciudad se arma con las calles reales de OpenStreetMap, descargadas de Overture Maps (release fijo) con `tools/maps/fetch_overture.py` y convertidas con `tools/maps/build_city_map.py` a `data/maps/<ciudad>.json` (versión de esquema 2).
- La ciudad se describe en `tools/maps/cities/<ciudad>.json`: recuadro (lon/lat), clases de calles que entran, escala, barrios, lugares famosos, glorietas y la ubicación real de cada negocio, casa, propiedad, gasolinera y del taxi inicial. `tools/maps/apply_places.py` copia los cruces elegidos a `config/balance.json`.
- El conversor une cruces muy cercanos, quita cabos sueltos y deja solo la parte donde se puede ir de cualquier cruce a cualquier otro respetando los sentidos. Las calles guardan su forma, clase y nombre.
- El juego ya no usa coordenadas de cuadrícula: cada cruce tiene posición en píxeles. Una "cuadra" es `block_px` píxeles (150 m reales); pagos, tiempos y gasolina se miden en cuadras reales de la ruta (`CityGraph.path_blocks`).
- Los pedidos salen cerca del taxi del jugador (`orders.spawn_radius_blocks`) y no van más lejos que `orders.max_trip_blocks`, para que el balance no dependa del tamaño de la ciudad.
- El mapa se dibuja en pedazos de 1024 px (`MapChunk`) para que el celular solo dibuje lo que se ve.
- Los datos son © colaboradores de OpenStreetMap (ODbL), vía Overture Maps; el crédito aparece en Ajustes.

## Consecuencias

- Una ciudad nueva es un JSON de configuración y una corrida del conversor (requiere Python con `tools/maps/requirements.txt`; no corre en el CI).
- Los ids de los cruces cambian si se regenera el mapa: siempre correr `apply_places.py` después.
- La simulación de 30 días usa un caché de árboles de Dijkstra (`RouteCache`) para seguir tardando unos 2 minutos.
