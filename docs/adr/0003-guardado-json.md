# ADR 0003: Guardado local en JSON firmado, sin motor de base de datos

Fecha: 15 dic 2026. Estado: aceptada.

## Decisión

La partida se guarda en `user://save.json` con número de versión, firma HMAC y dos copias de respaldo. Se escribe en un archivo temporal y luego se renombra. Los ajustes (idioma, sonido) van en ConfigFile.

## Por qué no otras opciones

- SQLite: plugin nativo por plataforma y nada que consultar en un idle.
- Resources `.tres`: cargar uno modificado puede ejecutar código.

## Consecuencias

- Hay que escribir migraciones entre versiones del guardado.
- La firma solo frena ediciones casuales; lo que vale dinero real se valida en el servidor (fase v4).

## Actualización (15 dic 2026, HU-14)

Los ajustes se guardan en `user://settings.json` (JSON simple) y no en ConfigFile: ConfigFile puede interpretar objetos y no queremos eso para un archivo que el jugador puede editar.
