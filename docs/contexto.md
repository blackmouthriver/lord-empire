# Contexto del proyecto

Lectura obligatoria al empezar cualquier sesión de trabajo. Resume qué es el juego, quiénes lo hacen y qué ya está decidido. El detalle vive en los documentos enlazados.

## El juego

- **Nombre:** Lord Empire: Taxi Tycoon.
- **Género:** tycoon / idle híbrido. Al inicio el jugador maneja un taxi y acepta pedidos; crecer significa automatizar (conductores, central, negocios, gerentes).
- **Historia:** Mateo Rivas (nombre editable), 29 años, lo pierde todo por culpa de Víctor Salgado (Grupo Salgado). Empieza con un taxi alquilado en Ciudad de México y termina como "Lord" de un imperio.
- **Pilar:** la evolución del personaje (nivel, título, vivienda, carro, ropa, habilidades, álbum). Si hay que recortar, esto se protege primero.
- **Público:** casual y de estrategia, 13+. Español e inglés.
- **Modelo:** gratis con anuncios recompensados opcionales, compras de lingotes y pase de temporada. Sin pagar para ganar, sin retiro de dinero real.
- **Plataformas:** Android en diciembre de 2027 (lanzamiento suave en noviembre). iOS en 2028.

## Equipo y forma de trabajo

- **jhonnatan:** decide, aprende Godot, hace el arte (Inkscape, Krita) y la música (LMMS), prueba en su Moto G22, maneja cuentas y tiendas. 4 a 5 horas diarias. PC con Windows 11.
- **Claude:** diseño, código GDScript, pruebas, documentación, revisión y CI.
- **Presupuesto:** cero. Solo pagos ya previstos: Google Play 25 USD (antes de septiembre 2027), Apple 99 USD/año (2028).
- **Sprints** de dos semanas. Todo cambio entra por pull request con CI en verde. Claude puede fusionar sus PR cuando el CI está en verde (autorizado por jhonnatan el 15 dic 2026) y avisa al hacerlo.

## Stack

Godot 4.8 + GDScript tipado, renderizador Compatibility, orientación vertical 720 × 1280. gdUnit4, gdtoolkit, pre-commit con gitleaks, GitHub Actions, SonarQube Cloud, Renovate y Dependabot. Guardado local en JSON firmado. Servidor desde la fase 4: Supabase (PostgreSQL). Detalle en `CLAUDE.md` y en `docs/adr/`.

## Documentos

| Documento | Para qué |
| --- | --- |
| `docs/progreso.md` | Estado actual, último avance y siguiente paso. Se actualiza al final de cada sesión |
| `docs/backlog.md` | Historias de usuario con criterios de aceptación y plan de sprints |
| `docs/decisiones.md` | Lista de todas las decisiones con fecha |
| `docs/ciclo-de-vida.md` | Qué falta en cada etapa del ciclo de vida y cuándo se resuelve |
| `docs/adr/` | Decisiones de arquitectura con su contexto |
| `docs/entorno-windows.md` | Instalación del entorno |
| Diseño v4 y plan del MVP | En la carpeta del proyecto de Claude: `diseño/Lord Empire - documento de diseño v4.docx` y `diseño/Lord Empire - plan de trabajo del MVP.docx` |
| Definición técnica | Claude Doc: https://claude.ai/artifact/SEbhUavzSYXaMkUuG2oM3V |
