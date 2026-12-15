# Ciclo de vida: lo que falta y cuándo se resuelve

Revisión del 15 dic 2026, aceptada por jhonnatan. El stack cubre cómo se escribe y se prueba el código; esta lista cubre lo que falta antes (planear y diseñar) y después (publicar y operar). Marca cada punto al resolverlo y enlaza dónde quedó.

## Antes del MVP (fase 0 y enero 2027)

- [x] **Tablero de trabajo.** Issues de GitHub por historia, etiquetas y un milestone por fase. Fuente: `docs/backlog.md`.
- [ ] **Estimación y velocidad.** Cada HU tiene horas estimadas; al cerrar cada sprint se anota estimado contra real en `docs/progreso.md`.
- [x] **Protección de main.** Regla del equipo (ADR 0006), porque GitHub Free no la permite en privados.
- [x] **Quién revisa y fusiona.** Claude fusiona sus PR con CI en verde y avisa (ADR 0006).
- [ ] **Diseño de interfaz.** Mapa de pantallas del MVP y guía: botones de mínimo 48 dp, zonas seguras, texto legible, contraste (F0-06, `docs/ui.md`).
- [x] **Orientación.** Vertical 720 × 1280 (ADR 0005).
- [ ] **Pipeline de arte.** Dibujar a 2× en Inkscape, PNG, nombres snake_case, atlas por pantalla, descarga total menor a 150 MB.
- [ ] **Logger común.** Niveles debug, info, warn, error; en producción solo warn y error (F0-05).
- [ ] **Reinicios diarios.** Hora local del celular con las defensas anti-trampa; revisar al tener servidor.
- [ ] **Más dispositivos de prueba.** Emulador de Android Studio con otras pantallas y los modelos de los probadores.

## Antes de monetizar (fase 4, agosto 2027)

- [ ] **Reporte de cierres.** Sentry para Godot (plan gratis, exportación Gradle), activo desde la prueba cerrada.
- [ ] **Analítica.** Lista de eventos (tutorial_step, trip_completed, stage_reached, purchase) y herramienta gratis.
- [ ] **Configuración remota y banderas.** Tabla en Supabase con valores por defecto dentro de la app.
- [ ] **Versionado.** SemVer 0.x hasta el lanzamiento; versionCode = número de build del CI; CHANGELOG desde los commits.
- [ ] **Subida automática** del AAB a la pista interna de Play Console.
- [ ] **Requisitos de Google Play.** Seguridad de datos, clasificación de contenido, público objetivo, política de privacidad, consentimiento UMP.
- [ ] **Créditos y licencias** de terceros dentro del juego (Godot MIT, gdUnit4, fuentes, sonidos).
- [ ] **Respaldo de archivos fuente** de arte y música en Google Drive; en Git solo PNG y OGG exportados.

## Antes del lanzamiento (octubre a diciembre 2027)

- [ ] **Android Vitals.** Revisión semanal; Play reduce la visibilidad con más de 1,09 % de cierres o 0,47 % de ANR.
- [ ] **Proceso de urgencias.** Rama hotfix, despliegue gradual al 10 %, detener el despliegue si hace falta.
- [ ] **Calendario de LiveOps** de 12 meses.
- [ ] **ASO:** ícono, capturas, video y descripción en es y en.
- [ ] **Comunidad:** respuesta a reseñas y un canal después del lanzamiento suave.
- [ ] **iOS sin Mac:** decidir en 2028 entre Mac propia, Mac en la nube o runners macOS. Mientras tanto, nada de APIs solo de Android fuera de services/.
