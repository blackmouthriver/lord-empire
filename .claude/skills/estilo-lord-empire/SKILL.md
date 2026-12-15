---
name: estilo-lord-empire
description: Usar al escribir o cambiar cualquier archivo .gd de Lord Empire. Reglas de capas, tipado, nombres, datos fuera del código y cómo escribir una clase de core/ con su prueba. Manda sobre cualquier otra skill de Godot si se contradicen.
---

# Estilo de código de Lord Empire

Estas reglas mandan sobre las skills genéricas de Godot (GodotPrompter) cuando se contradicen.

## Dónde va cada cosa

| Si el código... | Va en | Extiende |
| --- | --- | --- |
| Calcula una regla del juego (ruta, pago, nivel, salario) | `core/<área>/` | `RefCounted` |
| Avanza el tiempo de la economía | `sim/` | `RefCounted` |
| Guarda o cambia el estado de la partida | `managers/` (autoload) | `Node` |
| Habla con el celular, la tienda, anuncios o internet | `services/<servicio>/` interfaz + real + falsa | `RefCounted` |
| Dibuja o recibe toques | `scenes/<pantalla>/` | `Node2D` o `Control` |

## Reglas que se revisan en cada cambio

1. `core/` no usa `Time`, `randi()`, `randf()`, `FileAccess`, `get_tree()` ni nodos. Recibe tiempo, `RandomNumberGenerator` con semilla y configuración por parámetro.
2. Las escenas nunca cambian `GameState` directamente: llaman a un método del gestor (comando) y escuchan `EventBus`.
3. Tipado estático en todo: variables, parámetros, retornos y bucles (`for item: Order in orders`).
4. Ningún número de balance en el código: va en `config/balance.json` y se lee al cargar.
5. Ningún texto visible en el código: clave en `i18n/textos.csv` con columnas `es` y `en`, y `tr("CLAVE")`.
6. Dinero y cifras que crecen sin límite usan `BigNumber`, nunca `int` ni `float`.
7. Comentarios `##` en español en clases y funciones públicas de `core/`. Identificadores en inglés.
8. Funciones de máximo ~40 líneas; si crece, se divide.

## Receta: nueva clase de core/

1. Crea `test/unit/core/<área>/test_<nombre>.gd` primero, con los casos de los criterios de aceptación.
2. Crea `core/<área>/<nombre>.gd` con `class_name` en PascalCase, `extends RefCounted` y comentario `##`.
3. Corre `tools/run_tests.sh` (o `.\tools\run_tests.ps1`) hasta verde.
4. Corre `gdformat` y `gdlint` sobre los archivos.
5. Si la clase necesita un valor de balance, agrégalo a `config/balance.json` y a la prueba de config.

## Antes de terminar

- Las pruebas pasan y Godot no muestra advertencias nuevas al importar.
- `docs/progreso.md` actualizado si cambió el estado de una historia.
