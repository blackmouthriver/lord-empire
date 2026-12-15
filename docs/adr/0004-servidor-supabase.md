# ADR 0004: Supabase (PostgreSQL) como servidor futuro

Fecha: 15 dic 2026. Estado: aceptada.

## Decisión

Hasta agosto de 2027 no hay servidor propio; el ranking usa Google Play Games Services. Desde la fase v4 se usa Supabase en su plan gratis: Edge Functions para validar compras de Google Play y dar la hora confiable. En 2028, PostgreSQL de Supabase para guardado en la nube, eventos en vivo, socios y copa de empresas.

## Por qué

- Relacional: socios, empresas y rankings son tablas con relaciones.
- SQL estándar: se puede migrar a otro hosting de PostgreSQL.
- Firebase exige tarjeta (plan Blaze) para Cloud Functions; Spring Boot no tiene hosting gratis estable; Nakama exige operar una máquina.

## Consecuencias

- El plan gratis pausa el proyecto tras ~1 semana sin actividad: aceptable en desarrollo, no ocurre con jugadores activos.
- Row Level Security obligatoria en cada tabla; la llave de servicio nunca va en la app.
- El juego funciona sin internet; solo se pausa lo que depende del servidor.
