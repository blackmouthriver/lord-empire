# Resultados de la prueba de rendimiento

## motorola edge 30 neo (15 dic 2026)

Godot 4.8-stable, build debug, renderizador Compatibility. Modo "Prueba automática".

| Fase | FPS promedio | FPS peor 5 % | Dijkstra |
|---|---|---|---|
| 10 carros, sin lluvia | 90 | 90 | 972 µs |
| 25 carros, sin lluvia | 90 | 90 | 865 µs |
| 50 carros, sin lluvia | 90 | 90 | 740 µs |
| 50 carros, lluvia CPU | 90 | 90 | 760 µs |
| 50 carros, lluvia GPU | 90 | 86 | 788 µs |
| 100 carros, lluvia CPU | 90 | 90 | 652 µs |

Lectura manual con 50 carros: 163 draw calls y 56 MB de memoria.

**Veredicto: pasa** (meta: 50 carros con lluvia ≥ 55 FPS promedio y ≥ 45 FPS en el peor 5 %; Dijkstra < 2000 µs).

Notas:

- 90 FPS es el tope de la pantalla (90 Hz con V-Sync), así que la prueba no mide el margen real.
- Lluvia por CPU rinde igual o mejor que por GPU: usar CPUParticles2D.
- 163 draw calls es alto para gama baja; agrupar el dibujo de los carros cuando tengan arte real.
- Este equipo (Snapdragon 695) es más potente que el Moto G22 (Helio G37). Falta repetir la prueba en el G22.
