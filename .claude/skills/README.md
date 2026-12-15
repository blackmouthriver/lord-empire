# Skills de Claude para Lord Empire

Claude carga estas skills cuando la tarea coincide con su descripción.

## Propias del proyecto

| Skill | Para qué |
| --- | --- |
| `estilo-lord-empire` | Reglas de capas y código; mandan sobre cualquier otra skill |
| `historia-de-usuario` | Flujo de una HU: rama, pruebas primero, PR, cierre |
| `balance-economia` | Cambios en `config/balance.json` |
| `revision-seguridad` | Checklist para guardado, compras, red, permisos y plugins |
| `release-android` | Exportar, firmar, revisar y subir a Google Play |

## De terceros

Copiadas de [GodotPrompter](https://github.com/jame581/GodotPrompter) v1.18.1 (commit `27fb5b28aadc795f4bc5a1aac2c20ee5406c24ee`), licencia MIT en `LICENSE-GodotPrompter`. Revisadas el 15 dic 2026: solo texto, sin scripts. No se copiaron sus hooks ni su skill de enrutamiento (`using-godot-prompter`).

`godot-mentor`, `godot-testing`, `gdscript-patterns`, `godot-code-review`, `save-load`, `mobile-development`, `localization`, `responsive-ui`, `2d-essentials`, `camera-system`, `tween-animation`, `godot-optimization`, `event-bus`.

Para actualizarlas: comparar con la nueva versión de GodotPrompter, revisar el diff y copiar de nuevo en un PR. Si contradicen una ADR o `estilo-lord-empire`, manda lo del proyecto.
