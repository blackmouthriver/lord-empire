# Prueba de rendimiento en el Moto G22

Código desechable para responder una pregunta antes del MVP: ¿Godot 4.8 con GDScript y el renderizador Compatibility aguanta el barrio en un celular de gama baja? No es parte del juego y no sigue las reglas de capas.

## Qué mide

Un barrio de 8 × 10 = 80 intersecciones (el tamaño máximo que pide el diseño por barrio), carros que eligen destinos al azar y calculan su ruta con Dijkstra con heap, y lluvia de 400 partículas. La prueba automática recorre 6 cargas de 15 segundos cada una (unos 90 segundos en total):

| Fase | Carros | Lluvia |
| --- | --- | --- |
| 1 | 10 | no |
| 2 | 25 | no |
| 3 | 50 | no |
| 4 | 50 | CPUParticles2D |
| 5 | 50 | GPUParticles2D |
| 6 | 100 | CPUParticles2D |

## Cómo correrla

1. Conecta el Moto G22 por USB con la depuración activada.
2. En Godot, usa el despliegue en un clic (ícono de Android). Se instala una compilación de depuración.
3. En la pantalla inicial toca **Prueba de rendimiento** (el botón solo aparece en compilaciones de depuración).
4. Toca **Prueba automática**, deja el celular quieto, con brillo normal y sin cargarse, y espera unos 90 segundos.
5. Toma una captura de pantalla del resultado y compártela en el hilo del proyecto. También queda guardado en `user://rendimiento.txt`.

## Cómo se lee

| Resultado | Qué significa |
| --- | --- |
| 50 carros con lluvia: 55 FPS o más en promedio y 45 o más en el peor 5 % | Aprobado: seguimos con el diseño tal cual |
| Entre 40 y 55 FPS | Aprobado con ajustes: lluvia más liviana, menos carros NPC a la vez, A* en vez de Dijkstra |
| Menos de 40 FPS | Hay que revisar el enfoque antes del MVP (por ejemplo, dibujar carros en lote) |
| Dijkstra por encima de 2.000 µs | Rutas en caché o A*; el diseño ya lo prevé cuando la ciudad crezca |

Referencia en el CI (PC sin pantalla, no sirve para comparar FPS): Dijkstra unos 165 µs por ruta.
