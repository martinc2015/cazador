# DLC3 Shooter ? continuación local (sin publicar)

Continuación desde `bbeba78` (base previa `a91e7da`), con un único agente. No se publicó nada.

## Cambios aplicados en esta etapa

- **Personajes (geometría/proporciones/variedad en render):** además del shader anterior, se agregó variación procedural de cuerpo por instancia (ancho de hombros/cadera, extremidades y leve escala vertical) en `people.gdshader`. Mantiene los 20 perfiles, 900 peatones, atributos y rutas.
- **Materiales/personajes:** mejoras de piel/tela/cuero/cabello y rim/microdetalle en `people.gdshader` (sin regenerar texturas fuente MakeHuman).
- **Escenario/iluminación DLC3:** mejoras en `shooter/district.gd`, `shooter/sky.gdshader`, `shooter/leaves.gdshader` (cielo/haze, backlight de hojas, fachadas más profundas, mobiliario urbano visual simple). Sin cambios en obstáculos/jugabilidad.
- **Diferencia Alto vs Ultra:** Ultra más nítido y con mayor alcance/calidad (Windows: sombras/atlas/rango/LOD/mip más altos; DLC3 Ultra mantiene SSIL+SSR+niebla volumétrica+glow/ajuste). Alto queda por debajo (sin SSIL/SSR/volumétrica de Ultra) pero con SSAO y sombras mejoradas.
- **CPU/microtirones:** separación visual de peatones en shooter desactivada para LOD lejano y reducida a cada 3 ticks para LOD cercano/medio (`crowd.gd`). Reduce trabajo en escenas densas sin cambiar población ni mecánicas.
- **Arma/efectos/sangre:** fogonazo, humo, casquillos, retroceso y gotas/impactos mejorados (`arcade_blaster.gd`, `arcade_action.gd`, shaders de shooter). Límites de pools/cantidad conservados.

## Ragdoll (evaluación)

- No se implementó ragdoll esquelético completo. La arquitectura actual usa multimesh + skinning por shader (900 NPCs) y una simulación procedural de caída (`_step_fall`/`_fall_pose`/pliegues en shader). Un ragdoll físico por personaje requeriría esqueletos/cuerpos físicos por NPC y rompería rendimiento/memoria. Se mantuvo la solución procedural y se mejoró su integración visual.

## Verificación realizada

- `tests/dlc3.gd` (headless, audio Dummy): **OK**.
- `tests/graphics.gd` (headless, audio Dummy): **OK** (perfiles 0-3).
- `tests/reactions.gd` (headless, audio Dummy): **OK** (200 caídas consolidadas).
- Compilación local:
  - Windows: `.godot/shoot/release/JugarCazando.exe`
  - Web: `.godot/shoot/preview/index.html` (requiere servidor HTTP)

## Benchmarks FPS

- No ejecutados en esta sesión. Motivo: `tests/bench_shooter.gd` abre ventana 1920x1080 (borderless) y no pude garantizar ejecución sin interferir con el escritorio; AGENTS indica no abrir ventanas ni controlar/interferir escritorio. **No invento FPS.** Referencia previa: 116–143 FPS promedio, 1% lows 68–82 (RX 6600, 1080p Alto).

## Pendientes reales

- Medir FPS promedio, 1% lows y frame time en RX 6600, 1920x1080, Alto y Ultra (banco reproducible, sin interferir escritorio).
- Confirmar si Alto llega a 120 FPS estables y mejorar cruce/1% lows.
- Validación visual humana en Windows (geometría percibida, texturas/materiales, animaciones, ciudad, sombras) y smoke Web por HTTP; falta teléfono físico.
- Si hay microtirones en multitudes, perfilar frame pacing real (CPU/GPU) y ajustar hotspots concretos.
- Ultra sigue siendo más costoso por diseño; medir costo real y ajustar solo lo que no degrade calidad.
- Texturas fuente (atlas/relieve/abdomen) no regeneradas; geometría base MakeHuman no reemplazada.
- Ragdoll completo no implementado por costo/arquitectura.

No publicar sin autorización.
