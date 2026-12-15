---
name: release-android
description: Usar al preparar una versión de Lord Empire para el Moto G22, la prueba cerrada o Google Play: versión, exportación, firma, revisión del manifiesto, escaneo y subida.
---

# Publicar una versión de Android

## Antes de exportar

1. `main` con CI en verde y todas las historias de la versión cerradas.
2. Sube la versión en `project.godot` (`config/version`, SemVer 0.x hasta el lanzamiento). El versionCode es el número de build del CI.
3. Actualiza `CHANGELOG.md` con lo que cambió para el jugador, en español e inglés.

## Exportar

- Prueba en el celular: APK de depuración (del CI o despliegue en un clic).
- Google Play: AAB firmado con la llave de subida. La llave nunca está en el repositorio: va en GitHub Secrets (base64) y con respaldo cifrado fuera del repositorio. Google firma la versión final (Play App Signing).
- Renderizador Compatibility, arquitecturas arm64-v8a y armeabi-v7a, targetSdk al menos el que exija Google (API 36 desde ago 2026).

## Revisar antes de subir

- [ ] Permisos del manifiesto: solo INTERNET (y AD_ID con AdMob).
- [ ] Escaneo de la APK con MobSF sin hallazgos altos.
- [ ] Skill `revision-seguridad` pasada si hubo cambios de guardado, compras o red.
- [ ] Pruebas manuales PM-01 a PM-13 en el Moto G22.
- [ ] Tamaño de descarga menor a 150 MB.

## Subir

1. Pista interna de Play Console primero; luego prueba cerrada o producción.
2. En producción, despliegue gradual (10 %, luego 50 %, luego 100 %) vigilando Android Vitals: cierres por debajo de 1,09 % y ANR por debajo de 0,47 %.
3. Anota la versión, fecha y pista en `docs/progreso.md`.
