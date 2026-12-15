---
name: balance-economia
description: Usar al cambiar costos, pagos, salarios, curvas de nivel, tiempos u otros valores de config/balance.json de Lord Empire, o cuando jhonnatan pregunte si la economía está bien balanceada.
---

# Cambios de balance

## Reglas

- Todo valor de balance vive en `config/balance.json`. Nunca en el código.
- Cada cambio de balance va en su propio PR, separado de cambios de código.
- Curvas de partida del diseño v4: costo de mejora `costo_base × 1.15^n`; ingresos lineales con ×2 en niveles hito (10, 25, 50, 100); ganancias offline 2 h al inicio.
- Una economía sana tiene tantos sumideros como fuentes. Si un cambio solo agrega ingresos, propón también un sumidero.

## Pasos

1. Explica en una frase qué sensación se quiere cambiar (por ejemplo, "contratar al primer conductor tarda demasiado").
2. Cambia los valores en `config/balance.json` y actualiza `schema_version` si cambia la forma del archivo.
3. Corre la simulación de balance (HU-15, cuando exista) con la misma semilla antes y después.
4. Escribe en el PR una tabla antes/después: dinero por día, minuto de la primera contratación, dinero máximo a 30 días.
5. Verifica las metas: la primera contratación debe caer entre 10 y 25 minutos de juego activo (`balance_targets` en config).
6. Pide a jhonnatan que lo juegue 10 minutos en el Moto G22 y diga si se siente mejor.
