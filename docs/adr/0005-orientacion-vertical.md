# ADR 0005: Orientación vertical

Fecha: 15 dic 2026. Estado: aceptada.

## Decisión

El juego es vertical, con resolución base 720 × 1280 y estiramiento `canvas_items` con aspecto `expand` (en pantallas más altas se ve más mapa).

## Por qué

Los idle se juegan con una mano y en sesiones cortas. El mapa del barrio cabe en vertical con zoom y arrastre.

## Consecuencias

- Todo el arte y la interfaz se diseñan para vertical.
- Hay que respetar las zonas seguras del notch y de la barra de gestos.
