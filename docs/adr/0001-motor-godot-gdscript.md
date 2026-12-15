# ADR 0001: Godot 4.8 con GDScript tipado

Fecha: 15 dic 2026. Estado: aceptada.

## Contexto

Juego 2D móvil, presupuesto cero, Android primero e iOS en 2028. El equipo sabe programar pero no conoce Godot.

## Decisión

Godot 4.8 estable, edición estándar, GDScript con tipado estático obligatorio. Renderizador Compatibility (OpenGL ES 3) para soportar celulares de gama baja como el Moto G22. La versión se fija en `.godot-version` y solo se suben parches dentro de un sprint.

## Consecuencias

- Sin licencias ni regalías; exporta a Android e iOS.
- SonarQube no analiza GDScript: la calidad la cubren gdlint, gdformat y las advertencias de Godot.
- No hay herramienta madura de cobertura para GDScript: la regla es "toda función pública de core/ tiene prueba".
- C# queda descartado (exige .NET y su exportación móvil es menos madura).
