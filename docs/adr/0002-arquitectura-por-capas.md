# ADR 0002: Arquitectura por capas con núcleo puro

Fecha: 15 dic 2026. Estado: aceptada.

## Decisión

Capas `core/` (lógica pura), `sim/` (ticks y offline), `managers/` (estado y reglas), `services/` (plataforma con interfaz real y falsa) y `scenes/` (solo visual). Flujo en un sentido: comando → gestor → core → EventBus → escena.

## Consecuencias

- La lógica se prueba en milisegundos sin abrir el motor.
- Las ganancias offline usan la misma simulación que el juego activo.
- Tienda, anuncios y ranking se pueden simular en el PC hasta la fase v4.
- Más archivos y algo más de disciplina que poner todo en las escenas.
