---
name: historia-de-usuario
description: Usar al empezar, implementar o cerrar una historia de usuario (HU-XX o F0-XX) de Lord Empire. Lleva la historia del backlog a una rama, pruebas primero, código, lista de pruebas manuales y pull request con la plantilla.
---

# Flujo de una historia de usuario

## 1. Preparar

1. Lee la historia en `docs/backlog.md` y su issue en GitHub (misma clave).
2. Comprueba la definición de listo: criterios escritos, dependencias terminadas, valores de config propuestos. Si falta algo, pregúntale a jhonnatan antes de programar.
3. Crea la rama `hu-XX-descripcion-corta` desde `main` actualizado.
4. Pon la historia "En curso" en "Estado actual" de `docs/progreso.md`.

## 2. Pruebas primero

- Una prueba por criterio de aceptación que se pueda automatizar, en `test/unit/` o `test/integration/`.
- Nombres que digan el criterio: `test_rejecting_order_lowers_reputation`.
- Aleatoriedad con semilla fija; tiempo con `FakeClock`.
- Confirma que las pruebas nuevas fallan antes de implementar.

## 3. Implementar

- Sigue la skill `estilo-lord-empire`.
- Valores nuevos de balance en `config/balance.json`; textos nuevos en `i18n/textos.csv` (es y en).
- Commits pequeños con Conventional Commits: `feat(hu-04): ...`, `test(hu-04): ...`.

## 4. Verificar

- Pruebas en verde localmente, gdformat y gdlint sin errores.
- Escribe en el PR la lista de pruebas manuales (PM-xx del plan del MVP o nuevas) que jhonnatan debe correr en el Moto G22, con pasos y resultado esperado.

## 5. Pull request

- Usa la plantilla de `.github/pull_request_template.md`; enlaza la issue con `Closes #N`.
- Espera el CI en verde. Claude puede fusionar con squash cuando el CI está en verde y avisa a jhonnatan (ADR 0006).
- Una historia que cambia jugabilidad no se marca terminada hasta que jhonnatan confirme las pruebas manuales.

## 6. Cerrar

- Actualiza `docs/progreso.md`: bitácora con fecha, horas reales contra estimadas, estado actual.
- Si se decidió algo nuevo, agrégalo a `docs/decisiones.md`.
