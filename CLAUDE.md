# CLAUDE.md

Juego Lord Empire: Taxi Tycoon. Godot 4.8 + GDScript tipado. Equipo: jhonnatan (decide, arte, música, prueba en su Moto G22) y Claude (diseño, código, pruebas, documentación). Idioma de trabajo: español. Código e identificadores en inglés; comentarios y documentación en español.

## Arquitectura (obligatoria)

- `core/`: lógica pura. Extiende RefCounted, nunca Node. No usa `Time`, `randi()/randf()` sueltos ni `FileAccess`: recibe tiempo, semilla (RandomNumberGenerator) y configuración como parámetros. La prueba `test/architecture/test_layer_rules.gd` lo vigila.
- `managers/`: autoloads. `GameState` es el único estado; solo los gestores lo cambian mediante comandos. `EventBus` solo declara señales.
- `services/`: interfaz + versión real + versión falsa (ej. `GameClock`, `SystemClock`, `FakeClock`). Plugins de tienda, anuncios y Play Games recién en la fase v4.
- `scenes/`: solo dibujan, escuchan el EventBus y envían comandos. Nunca cambian dinero o estado directamente.
- Flujo: escena → comando → gestor → regla de core → EventBus → escena.
- Balance en `config/*.json`, textos en `i18n/textos.csv` (es, en). Nada de números mágicos ni textos visibles en el código.
- Guardado: JSON versionado + HMAC + respaldo. Nunca cargar `.tres` ni scripts desde `user://`.
- Renderizador: Compatibility (OpenGL ES 3). El celular de referencia es un Moto G22 (gama baja).

## Código limpio

- Tipado estático en todo (la advertencia `untyped_declaration` es error).
- snake_case en funciones y variables, PascalCase en clases, MAYÚSCULAS en constantes.
- Funciones de máximo ~40 líneas, archivos de máximo 400 (gdlint revisa el archivo).
- Comentarios `##` en clases y funciones públicas de core/.
- gdformat y gdlint deben pasar (`gdlintrc` en la raíz).

## Pruebas

- Toda función pública de `core/` tiene al menos una prueba en `test/unit/` (misma ruta que el archivo).
- Aleatoriedad siempre con semilla fija en las pruebas.
- Correr: `tools/run_tests.sh` (Linux/CI) o `.\tools\run_tests.ps1` (Windows) con la variable `GODOT`.
- Una historia de usuario termina cuando: criterios cumplidos, pruebas en verde aquí y en el CI, pruebas manuales PM-xx en el Android, textos es/en, pull request revisado.

## Flujo de trabajo

- Rama por historia: `hu-XX-descripcion`. Pull request con la plantilla de `.github/`.
- Commits Conventional Commits.
- Plugins nuevos solo vía `addons.lock.json` + `tools/install_addons.py`; nunca editar `addons/` a mano.
- Decisiones importantes: una ADR en `docs/adr/`.
- Nunca subir keystores, `.env`, `export_credentials.cfg` ni contraseñas.
