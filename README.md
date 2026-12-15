# Lord Empire: Taxi Tycoon

Juego móvil híbrido activo/idle para Android (2027) e iOS (2028), hecho en Godot 4.8 con GDScript.
Empiezas manejando un taxi alquilado en Ciudad de México y terminas como dueño de un imperio.

## Empezar

1. Sigue [docs/entorno-windows.md](docs/entorno-windows.md) para instalar todo.
2. Instala los plugins fijados: `py tools/install_addons.py`
3. Abre `project.godot` con Godot 4.8.
4. Corre las pruebas: `.\tools\run_tests.ps1`

## Estructura

| Carpeta | Qué va ahí |
| --- | --- |
| `core/` | Lógica pura (grafo, economía, BigNumber). Sin nodos, sin hora, sin archivos. |
| `sim/` | Simulación por ticks y ganancias offline. |
| `managers/` | Autoloads: EventBus, GameState, Services. |
| `services/` | Interfaces de plataforma con versión real y falsa (reloj, tienda, anuncios). |
| `scenes/` | Escenas visuales. Solo dibujan y envían comandos. |
| `data/`, `config/`, `i18n/` | Contenido, balance (JSON) y textos es/en (CSV). |
| `test/` | Pruebas de gdUnit4: `unit/`, `integration/`, `architecture/`. |
| `docs/adr/` | Decisiones de arquitectura. |

## Reglas

- `main` siempre funciona. Cada historia va en su rama (`hu-04-ruta-dijkstra`) con un pull request.
- Commits con Conventional Commits: `feat:`, `fix:`, `test:`, `docs:`...
- Nunca se suben llaves, keystores ni contraseñas.
- Detalle completo en [CLAUDE.md](CLAUDE.md) y en el documento de definición técnica.
