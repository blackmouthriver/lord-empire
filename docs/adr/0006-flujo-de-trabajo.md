# ADR 0006: Flujo de trabajo y fusión

Fecha: 15 dic 2026. Estado: aceptada.

## Contexto

GitHub Free no permite reglas de protección de ramas en repositorios privados, así que el CI no puede bloquear técnicamente un push a main.

## Decisión

- Nadie hace push directo a main. Todo cambio entra por pull request.
- Un PR se fusiona solo con el CI en verde, con squash.
- Claude puede fusionar sus propios PR cuando el CI está en verde y avisa a jhonnatan al hacerlo (autorizado el 15 dic 2026).
- Los PR que cambian jugabilidad se prueban antes en el Moto G22 con el APK del CI, cuando exista ese paso.

## Consecuencias

La disciplina reemplaza a la protección técnica. Si el proyecto pasa a un plan de pago o se vuelve público, se activa la protección de main.
