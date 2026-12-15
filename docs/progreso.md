# Progreso

Bitácora del proyecto. Al empezar una sesión se lee "Estado actual"; al terminarla se actualiza y se agrega una entrada arriba en "Bitácora".

## Estado actual

- **Fase:** 0, fundación (15 dic 2026 a 3 ene 2027).
- **Hecho:** repositorio con estructura, CI en verde, backlog del MVP, documentos de memoria, skills de Claude, prueba de rendimiento lista, modelo económico v1 (`docs/balance/modelo-economico.xlsx`) con todas las metas en OK.
- **En curso:** sprint 1 adelantado. HU-01 fusionada (PR 47, falta PM-03 en el celular). HU-04 fusionada (PR 48, falta PM-04). HU-02 Recibir pedidos en PR (falta parte de PM-04). F0-01 y F0-02 (jhonnatan), repetir la prueba de rendimiento en el Moto G22.
- **Siguiente:** sprint 2: HU-03 Aceptar o rechazar, HU-05 Cobrar, HU-06 Gasolina, HU-08 Nombre, HU-16 Ticks. Revisar con la simulación (HU-15) si la distancia de los pedidos al azar (promedio mayor que las 6 cuadras del modelo) necesita un tope. F0-05 y F0-06 siguen pendientes.
- **Bloqueos:** ninguno.

## Bitácora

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
