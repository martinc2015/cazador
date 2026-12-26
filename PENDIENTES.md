# DLC3 Shooter ? continuación local (sin publicar)

Base: `911dc64` (continuación sobre DLC3). No se publicó nada.

## Avances de esta sesión (nuevos)

- **Benchmark sin foco (implementado, no validado en esta sesión):** `tests/bench_shooter_silent.gd`. Intenta ejecutar sin robar foco (`WINDOW_FLAG_NO_FOCUS`, minimizada, posición fuera de pantalla) y guarda CSV/PNGs por vista (`inicio/cruce/lateral/disparo`). Limitación: Godot en Windows puede igualmente crear/mostrar ventana según driver/plataforma; no se confirmó medición GPU válida sin interferencia porque no se observó una corrida completa en esta sesión.
- **Textura de relieve HD (nueva):** se generó `assets/peatones/relieve_hd.webp` (derivada proceduralmente desde `relieve.webp`, 4096x4096) y `graphics.gd` la usa en Alto/Ultra Windows cuando existe. Es una mejora de textura/material, no regeneración PBR completa de piel/ropa/cabello.
- **Detalle arquitectónico adicional (DLC3):** `shooter/district.gd` suma equipos/cornisa de azotea (visual only, sin colisión/obstáculos).

## Verificación de esta sesión

- `tests/dlc3.gd` (headless, audio Dummy): **OK**.
- `tests/graphics.gd` (headless, audio Dummy): **OK**.
- Compilación local:
  - Windows: `.godot/shoot/release/JugarCazando.exe`
  - Web: `.godot/shoot/preview/index.html` (requiere servidor HTTP)

## No logrado / pendiente (real)

- **Modelos 3D originales de personajes (geometría/rostros/manos/cabello):** no rehechos en fuente MakeHuman/.res. Solo hay variación procedural previa en shader.
- **Texturas PBR completas (albedo/normal/roughness) de piel/ropa/cabello:** no generadas; solo relieve HD derivado.
- **Más variedad de vestimentas/rostros/estilos:** no ampliada en assets; pendiente.
- **Animaciones de caminata/carrera/movimientos:** no se creó nuevo set de animaciones; pendiente.
- **Físicas híbridas cercanas/ragdoll parcial:** no implementado; sigue caída procedural.
- **Detalle urbano profundo (calles/veredas/vegetación/mobiliario) y calidad de iluminación/reflejos/AO:** mejora parcial pequeña; falta pasada mayor.
- **Benchmark real sin interferencia + mediciones reales + optimización por cuellos de botella:** mecanismo creado, medición no cerrada.
- **Objetivo 120 FPS estables Alto RX 6600 1080p y mejora 1% lows:** sin medición nueva; no confirmado.
- Mantener 900 peatones y mecánicas: **sin cambios**.

No publicar sin autorización.
