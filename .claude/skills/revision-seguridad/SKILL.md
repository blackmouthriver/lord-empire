---
name: revision-seguridad
description: Usar antes de abrir o fusionar un PR de Lord Empire que toque guardado, tiempo, compras, anuncios, red, servidor, permisos de Android, plugins o secretos.
---

# Revisión de seguridad

Referencia: OWASP MASVS y la tabla de amenazas del documento de definición técnica. Responde cada punto que aplique en la sección Seguridad del PR.

## Guardado y tiempo

- [ ] El guardado se escribe en archivo temporal y luego se renombra; hay respaldo.
- [ ] Se verifica la firma HMAC al cargar; un archivo alterado usa el respaldo.
- [ ] Hay límites de cordura al cargar (el dinero no salta ×1000 entre guardados).
- [ ] Nunca se carga `.tres`, `.res` ni scripts desde `user://`.
- [ ] El tiempo offline tiene tope y no paga si la hora retrocede.

## Dinero real

- [ ] Los lingotes comprados se entregan solo después de validar el recibo en el servidor.
- [ ] La recompensa de un anuncio se entrega solo con la confirmación del SDK.
- [ ] Nada que se compre con dinero real da ventaja contra rivales o en el ranking.

## Red y servidor

- [ ] Ninguna llave de servicio, token o contraseña en el código ni en `config/`.
- [ ] Toda tabla de Supabase tiene Row Level Security.
- [ ] Si el servidor no responde, el juego sigue funcionando sin internet.

## Android y dependencias

- [ ] El manifiesto solo pide INTERNET (y AD_ID cuando haya AdMob).
- [ ] Plugins nuevos solo vía `addons.lock.json` con etiqueta y commit fijos, de fuentes reconocidas.
- [ ] gitleaks pasa; no hay keystores, `.env` ni `export_credentials.cfg` en el diff.

Si algo falla, el PR no se fusiona hasta corregirlo o hasta que jhonnatan acepte el riesgo por escrito en el PR.
