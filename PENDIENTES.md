# DLC3 Shooter ? continuación local (sin publicar)

Se retomó `a91e7da` con un único agente, conservando los avances. No se publicó nada.

## Cambios aplicados en esta continuación

- **Personajes/shader (`people.gdshader`)**: mejor respuesta de piel (shadow wrap, rim, relieve/ruido micro), tela con más variación de rugosidad y grano, cuero/cabello con mejor brillo y back/rim. Mantiene compatibilidad (fallback sin relieve fino cuando no aplica).
- **Iluminación/escenario DLC3 (`shooter/district.gd`, `shooter/sky.gdshader`, `shooter/leaves.gdshader`, `shooter/paving` sin cambios de lógica de colisión)**: ambiente más rico (tono/exposición/niebla/glow), cielo con haze/sol más definido, hojas con backlight, fachadas con más profundidad (marcos, toldo, cajas de utilidad, zócalos) y mobiliario urbano visual simple (bancos/basureros) sin registrar obstáculos en gameplay.
- **Perfil Ultra (DLC3)**: `configure()` completa Ultra con SSIL+SSR+niebla volumétrica, mejor glow/ajuste de color y sombras direccionales más definidas; Alto mantiene SSAO y mejora sombras/niebla sin activar SSIL/SSR volumétrico. Perfiles Bajo/Medio/Alto/Ultra siguen aplicándose por `graphics.gd` + configuración DLC3.
- **Metralladora/efectos (`arcade_blaster.gd`, `shooter/flare.gdshader`, `shooter/smoke.gdshader`, `shooter/receiver`/prop sin cambio geométrico riesgoso)**: retroceso/temblor más marcado, fogonazo más intenso, humo más suave/visible, eyección de casquillos más legible.
- **Sangre/impactos (`arcade_action.gd`)**: gotas más finas y alargadas (mesh más delgado/largo), ráfagas y niebla ajustadas, chispas de impacto un poco más visibles. Se mantienen límites de pools/cantidad por calidad y manchas acotadas.
- **Microtirones/CPU (cambio conservador)**: separación visual de peatones en shooter se recalcula cada 2/3/4 ticks según LOD (antes 2/4), reduciendo trabajo de CPU en multitudes lejanas/medias sin cambiar rutas ni población.
- **Corrección**: HUD de bajas sin carácter corrupto (`KO`).

## Verificación realizada

- `tests/dlc3.gd` (headless, audio Dummy): **OK**.
- `tests/graphics.gd` (headless, audio Dummy): **OK** (perfiles 0-3, clasificación PC/móvil).
- `tests/reactions.gd` (headless, audio Dummy): **OK** (200 caídas consolidadas, auditoría de zonas/lados).
- Compilación local:
  - Windows: `.godot/shoot/release/JugarCazando.exe`
  - Web: `.godot/shoot/preview/index.html` (requiere servidor HTTP)

No se ejecutó benchmark gráfico FPS en esta sesión (el banco `tests/bench_shooter.gd` abre ventana/toma corrida de medición dedicada); no invento FPS.

## Estado de objetivos

- Mejora gráfica visible en personajes, iluminación, sombras, escenario y efectos: **aplicada** (pendiente validación visual humana en sesión interactiva).
- Metralladora/animaciones/sangre/efectos: **mejorados**.
- Perfil Ultra: **completado/verificado en código y prueba de perfiles**; falta medición de costo FPS dedicada.
- Optimización CPU/GPU/memoria y 120 FPS estables en Alto con mejores 1% lows: **parcial/no confirmado**. Hubo un ajuste conservador de CPU (separación por LOD), pero falta benchmark comparativo en RX 6600/1080p Alto para confirmar 120 FPS y 1% lows.
- Errores gráficos/microtirones: **mitigación parcial** (no se observó regresión en pruebas headless; falta corrida larga/perfilado real).

## Pendientes reales

- Medir FPS/1% lows en RX 6600, 1920x1080, Alto (y comparar con 116–143 FPS / 1% lows 68–82 previos) con el banco reproducible.
- Validar visualmente en Windows la mejora de materiales/personajes/escenario y ausencia de artefactos.
- Validar Web en servidor HTTP (carga/render DLC3) y smoke táctil; no hay prueba en teléfono físico.
- Revisar si quedan microtirones en cruce/disparo en sesión real y perfilar si persisten (CPU/GPU frame pacing).
- Ultra sigue siendo el perfil más costoso: medir su costo real tras estos cambios.
- No reemplazo de topología MakeHuman ni ragdoll esquelético completo (fuera de este cambio).

No publicar sin autorización.
