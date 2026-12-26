# DLC3 — Estado actual sobre `58bb40b` (26/12/2026, local, sin publicar)

Esta sección reemplaza los estados y próximos pasos del traspaso anterior que figura debajo. Se reutilizaron los intermedios MakeHuman de `C:/tmp`; no se descargaron ni regeneraron los veinte perfiles.

## Completado en esta continuación

- **GLB → `.res` resuelto** en `tools/convert_humanoid.gd` + `tools/humanoid_converter.gd`: descarta texturas durante la importación (el juego usa atlas), registra cada etapa, genera la escena para obtener `ArrayMesh` y `Skin`, crea la carpeta destino y comprueba errores de guardado. El GLB MakeHuman y el diagnóstico Blender terminaron y escribieron los tres `.res`.
- **Huesos por nombre, no por orden**: toma los binds reales del `Skin` y el `Skeleton3D`; acepta el orden distinto exportado por Blender. Ordena todas las influencias y normaliza las dos dominantes. Valida nombres, streams, índices, pesos, transform local y valores finitos. No retargetea pivotes ni garantiza compatibilidad de un rig arbitrario con `walk.res`.
- **LOD reales**: exige tres mallas `*_cerca`, `*_medio`, `*_lejos` con conteos decrecientes. Se eliminó la eliminación de triángulos por stride. El diagnóstico Blender ahora crea LOD con Decimate; no se usa en runtime.
- **Piloto MakeHuman mejorado, perfil 0**: `tools/pack_makehuman_glb.py` empaqueta los intermedios CC0 existentes, sus índices Meshoptimizer y el parpadeo como morph `blink`. Recalcula normales ponderadas por ángulo, manteniendo geometría, atlas, telas y pivotes. La conversión conserva CUSTOM0 y UV2 del shader.
- **Integración solo en DLC3**: `city.gd` activa `crowd.dlc3_models`; `crowd.gd` carga `shooter/people/humano_00_*.res` y dispone de fallback si falta el recurso. Los otros 19 perfiles y los modelos de los demás modos quedan conservados. No se amplió a 40 perfiles.
- **Animaciones conservadas y comprobadas**: parpadeo relativo coincide dentro de 0,01 mm; CPU skinning comparado en los 32 frames de `walk.res` para los tres LOD. Máximo desplazamiento respecto al original: **0,543906 mm**, por una unidad de cuantización de peso en algunos vértices (se evita el round-trip Color8 legado). No se creó una marcha nueva ni paleta para el prototipo procedural.
- **900 peatones / 20 perfiles / 60 MultiMesh conservados**. Perfil 0: **18.328 / 3.565 / 823 vértices**, **31.098 / 5.199 / 979 triángulos**; mismos presupuestos que el original. Los tres recursos suman 750.790 bytes, frente a 763.253 del original. Shader y simulación por personaje sin cambios.

## Verificado en esta continuación

Todas las ejecuciones fueron sin ventana visible y sin sonido; no se controló el escritorio.

- `tests/humanoid_conversion.gd`: OK. Fixture de esqueleto invertido y pesos sin ordenar; rechazo de hueso desconocido; geometría, winding, UV, materiales, atributos, blink y 32 poses del piloto. 20.477 normales revisadas entre los tres LOD.
- `tests/dlc3.gd`: OK, incluyendo carga real de los tres recursos del piloto, 900 peatones, 60 lotes, otros 19 perfiles intactos y fallback fuera de DLC3.
- `tests/graphics.gd`: OK, cuatro niveles, clasificación GPU y escala móvil.
- Exportaciones **Windows y Web**: OK, locales en `.godot/dlc3-conversion/windows/` y `web/`; logs verifican los tres nuevos `.res` incluidos. No se publicaron. Mecanismo de versiones/fecha/autor sin cambios.
- **Web runtime**: `tests/web_dlc3_smoke.py` llegó desde el menú hasta DLC3, `ciudad_lista`, con captura `.godot/dlc3-conversion/web-dlc3.png`. Chromium headless, 1280×720, SwiftShader, audio silenciado, servidor solo en loopback y cerrado al terminar. Sin excepciones JS ni errores GDScript observados. Advertencia conocida del motor: `Occlusion culling is disabled at build-time` (con su línea de stack); no se confundió con un error de aplicación.
- Blender 4.2.23 background: generó el GLB diagnóstico y el conversor escribió sus tres LOD con mapeo de huesos no identidad. Blender reporta warnings de malla/modificador en este prototipo experimental; no promover a producción sin resolverlos.
- Logs y artefactos de prueba: `.godot/dlc3-conversion/` (ignorados por Git).

**Sin verificar:** FPS/GPU real después del piloto, revisión visual comparativa cercana de cara/manos/ciclo de marcha y ejecución renderizada de Windows. Los benchmarks históricos de RX 6600 no son mediciones de esta revisión. Los presupuestos geométricos y lotes se conservaron; eso no reemplaza un benchmark. No se abrió el juego visible.

## Próximos pendientes, en orden

1. Revisar visualmente el perfil 0 en distancias cerca/medio/lejos y durante parpadeo, marcha y caídas, con comparación fija contra el original. La captura web actual es un smoke del distrito, no una galería comparativa de detalle.
2. Medir Alto/Ultra con GPU real y las condiciones históricas (900, 1080p, seed 1020, warmup 60 / samples 120) antes de extender el piloto. Respetar la instrucción de no interferir con el escritorio; no usar resultados SwiftShader como FPS de Windows.
3. Si la revisión y el benchmark lo validan, aplicar el empaquetado/conversión a más perfiles MakeHuman. Mantener atributos y 20 perfiles hasta validar cada ampliación; 40 continúa pospuesto.
4. Si se retoma el rig procedural Blender: corregir warnings, anatomía/ropa/UV y bakear o retargetear marcha con sus propios pivotes. Los nombres correctos por sí solos no habilitan usar `walk.res` existente.
5. Pendientes gráficos previos conservados: Ultra en cruce/disparo; A/B MSAA 4x / SSR / volumétrica con medición. Integrar los mapas de paredes solo tras revisión de materiales.
6. Publicación deshabilitada por pedido del usuario. No hacer push a `main` (despliega automáticamente). Los cambios ajenos de audio, imágenes, web y UIDs preexistentes se conservaron.

Reproducción del piloto y condiciones del conversor: `shooter/people/README.md`.

---

## Historial: informe de traspaso anterior (cacec88)

Revisión final de los cambios acumulados sobre DLC3 (commits locales `519e172`..`cacec88`, base previa `a91e7da`). No se hizo push (ver “Git / publicación”).

## 1) Estado real (verificado vs experimental)

### Integrado y verificado en runtime (DLC3)
- **Precalentado de FX de disparo** (`arcade_action.gd`): `_prewarm_fx()` al activar control, sin dejar entradas en pools. Corrige picos de primer disparo (medido).
- **Benchmark GPU real** (`tests/bench_shooter_silent.gd`): ejecuta Vulkan real (no headless), ventana borderless sin foco fuera de pantalla (no minimizada), seed fija (`--seed 1020`), warmup+samples, CSV/log progresivo, capturas por vista, overrides A/B (`--no-ssil --no-ssr --no-volfog --msaa --shadow-atlas --shadow-range`). Métricas: avg FPS, 1% low, avg/p95/p99 frame ms, draw calls, primitives, GPU ms avg, CPU render ms avg, CPU lógica ms avg, memoria estática, VRAM, objetos.
- **Ajuste Ultra (rendimiento, mantiene perfil Ultra distinto de Alto)** (`graphics.gd`): Ultra Windows = atlas 4096, shadow range 144, cascades 2, LOD 16/42/96, MSAA 8x, mip -0.45, lamp range 104. SSIL/SSR/niebla volumétrica siguen activos en Ultra por `shooter/district.gd`.
- **Separación de multitudes** (`crowd.gd`): LOD lejano omite separación; cercano/medio cada 3 ticks (reduce CPU). Seed reproducible (`route_seed`).
- **PBR personajes (mapas globales, no por parte)** (`people.gdshader`, `crowd.gd`, `graphics.gd`): usa `atlas_normal.webp` + `atlas_roughness.webp` en High/Ultra Windows cuando existen; fallback seguro. `atlas_pbr.webp` generado pero no cableado como albedo principal.
- **Assets nuevos generados (presentes en repo):** `assets/peatones/atlas_normal.webp`, `atlas_roughness.webp`, `atlas_pbr.webp`, `assets/peatones/relieve_hd.webp`, `shooter/wall_normal.png`, `shooter/wall_roughness.png` (este último par no integrado en materiales de ciudad).
- **Mejoras visuales previas conservadas**: shader de personas (rim/shadow wrap/microdetalle/variación corporal), distrito/cielo/hojas/pavimento/arma/sangre (ver commits). No se tocaron otros DLC/modo principal.

### Experimental / no integrado (NO en runtime)
- `tools/generate_rigged_humanoid.py`: genera GLB rigged (15 huesos) por Blender CLI. Exporta GLB (probado), pero **no integrado al juego**.
- `tools/convert_humanoid.gd`: conversor base GLB→`.res` (UV2/CUSTOM0/LODs). **No completó conversión exitosa** del prototipo.
- `tools/generate_humanoid.py`: generador simple inicial (GLB no rigged útil para formato juego).
- No hay modelos humanos nuevos cargados por `crowd.gd`/`game_session.tscn`.

## 2) Conteos reales confirmados
- Perfiles/variantes: **20** (`crowd.gd`: `const VARIANTS := 20`).
- Peatones: **900** (`528 + 372`, `PEDESTRIAN_COUNT`).
- Mecánicas/atributos existentes conservados (sin cambios funcionales de gameplay fuera de FX prewarm).

## 3) Últimos benchmarks válidos (RX 6600, Vulkan Forward+, 1920x1080, 900 peatones, seed 1020, 120 samples, 60 warmup, vsync off, ventana no-focus offscreen no minimizada)

### Alto (level 2) — OK objetivo 120 FPS
| Vista | Avg FPS | 1% low | P99 ms | Draw calls | Primitives | GPU ms | VRAM |
|---|---:|---:|---:|---:|---:|---:|---:|
| inicio | 263.07 | 211.28 | 4.68 | 381 | 2,486,285 | 7.98 | 712.8 MB |
| cruce | 219.30 | 184.74 | 5.34 | 347 | 2,714,573 | 8.62 | 712.8 MB |
| lateral | 264.63 | 220.65 | 4.53 | 336 | 1,655,431 | 7.57 | 712.8 MB |
| disparo+FX | 157.33 | 142.27 | 6.99 | 397 | 3,813,736 | 10.54 | 712.9 MB |

### Ultra (level 3) — mejorado, parcial vs 60 estable
| Vista | Avg FPS | 1% low | P99 ms | Draw calls | Primitives | GPU ms | VRAM |
|---|---:|---:|---:|---:|---:|---:|---:|
| inicio | 98.98 | 85.95 | 11.47 | 507 | 10,019,431 | 14.95 | 998.9 MB |
| cruce | 53.25 | 48.62 | 20.53 | 567 | 25,541,516 | 23.67 | 999.5 MB |
| lateral | 115.83 | 101.50 | 9.72 | 381 | 4,915,248 | 13.38 | 999.5 MB |
| disparo+FX | 57.03 | 51.34 | 19.16 | 590 | 22,585,195 | 22.40 | 999.6 MB |

Notas de medición: `tests/bench_shooter_silent.gd` confirma cuadros por `frame_post_draw`. GPU ms (viewport) puede no coincidir 1:1 con wall-clock por pipeline asíncrono; usar frame ms/1% low/FPS como referencia. No hay comparación offscreen vs visible.

## 4) Herramientas / rutas / comandos

- **Godot 4.7.2 stable** (ya usado por proyecto): `C:\Users\castr\AppData\Local\Temp\tortugas-godot\Godot_v4.7.2-stable_win64_console.exe` (también hay copia en `sombra-music-0ae64cfa`).
- **Blender portable 4.2.23 LTS** (descargado oficial, temp): zip `C:\Users\castr\AppData\Local\Temp\opencode\blender-4.2.23-windows-x64.zip`, exe `C:\Users\castr\AppData\Local\Temp\opencode\blender-4.2.23-windows-x64\blender.exe`.
- **Python**: `C:\Users\castr\AppData\Local\Programs\Python\Python312\python.exe` (Pillow + numpy disponibles).
- **MakeHuman**: no instalado.

Comandos útiles:
- Tests DLC3: `& $godot --headless --audio-driver Dummy --path . --script tests/dlc3.gd`
- Tests gráficos: `& $godot --headless --audio-driver Dummy --path . --script tests/graphics.gd`
- Benchmark (GPU real): `& $godot --path . --disable-vsync --audio-driver Dummy --script res://tests/bench_shooter_silent.gd -- --output <dir> --quality 2 --samples 120 --warmup 60 --seed 1020`
- Export Windows: `& $godot --headless --path . --export-release Windows .godot/shoot/release/JugarCazando.exe`
- Export Web: `& $godot --headless --path . --export-release Web .godot/shoot/preview/index.html`
- Blender GLB: `& $blender --background --python tools/generate_rigged_humanoid.py -- --out <out.glb> --seed 1 --sex male --height 1.72`
- Conversor (pendiente de depurar): `& $godot --headless --path . --script res://tools/convert_humanoid.gd -- <glb> <style_index> <fabric> <out_dir_res_or_user>`

## 5) Pipeline Blender / conversión: motivo concreto de falla

- El export GLB rigged por Blender CLI funcionó (se generó GLB). La conversión Godot no completó: el script `tools/convert_humanoid.gd` se ejecutó en headless pero no emitió salida y quedó sin terminar (proceso terminado manualmente tras no producir resultado). No se obtuvo `.res` de salida.
- Causas probables a depurar (sin confirmar por falta de log útil):
  1. Import GLTF en headless puede quedar lento/bloqueado con la configuración usada.
  2. El conversor asume malla/arrays directos; el primer error visto fue `ImporterMesh` vs `ArrayMesh` (corregido parcialmente), pero no se revalidó hasta completar.
  3. Orden de huesos del GLB puede no coincidir con el orden esperado por `walk.res`/shader (15 huesos: pelvis,spine,head, thigh/calf/foot/upperarm/lowerarm/hand L/R). Sin mapeo explícito por nombre, el skinning puede salir roto.
  4. LOD por decimación de triángulos (stride) es inválido para calidad real (agujeros); sirve solo como placeholder.
  5. No se generó `walk`/stride ni blink raw compatibles para el nuevo esqueleto.

## 6) Lo intentado y no funcionó / no usar como “solución”
- Prewarm FX añadiendo partículas a pools: rompía test DLC3 (espera `effects.size()==1` tras primer disparo). Solución válida: prewarm con nodos temporales que no se agregan a pools.
- Ejecutar benchmark con `--script` después de `--`: Godot no lo ejecutó como script (no generó CSV). Correcto: `--script res://... -- --args`.
- Minimizar ventana para benchmark: puede distorsionar render; no usar.
- Medición anterior por wall-clock `process_frame` reemplazada por `frame_post_draw` para confirmar cuadro renderizado.
- Conversión GLB→res: ejecución inconclusa (sin salida). No asumir que funciona.

## 7) Git / publicación
- Rama local `main` adelantada respecto a `origin/main` (8 commits locales). **No se hizo push**.
- Push NO seguro para “solo guardar”: `.github/workflows/version-deploy.yml` se dispara en `push` a `main` y despliega a GitHub Pages (publicación automática).
- Cambios locales no commiteados dejados tal cual (no son de esta tarea): `assets/audio/pulso.wav.import`, varios `.uid` y archivos en `imagenes/`/`web/` listados por `git status`.

## 8) Próximos pasos recomendados (prioridad)
1. **Depurar conversor GLB→.res con log visible**: correr con salida completa (sin `Select-Object`), guardar log; validar carga GLTF, tipo de malla (`ImporterMesh`/`ArrayMesh`), conteo de vértices/índices/huesos. Confirmar que escribe `.res` en `user://` o ruta absoluta.
2. **Mapear huesos por nombre** (no por orden): construir tabla nombre→índice del esqueleto GLB y reordenar JOINTS/WEIGHTS al orden esperado por shader/walk.
3. **Validar 1 prototipo en escena aislada**: cargar `.res` generado en un test/script, comprobar UV2/CUSTOM0, skinning con `walk.res` existente (puede deformar si pivotes distintos) y luego ajustar pivotes/skeleton.
4. **Resolver animación**: o reutilizar walk/stride adaptando esqueleto a pivotes compatibles, o regenerar `walk.raw`/`stride` para el nuevo rig (requiere portar lógica de `humans.py`).
5. **LODs reales**: generar LODs en Blender (decimate modifier) o exportar 3 mallas; no usar stride de triángulos.
6. **Integrar 1 perfil en DLC3 sin tocar los otros 19** (fallback), probar `tests/dlc3.gd` + visual.
7. **Escalar a 40 perfiles** solo tras validar 1; luego benchmark Alto/Ultra.
8. **Ultra**: si se busca >=60 estable en cruce/disparo, probar MSAA 4x solo Ultra o bajar SSR/volumetric (con medición A/B).

## 9) Verificación final
- `tests/dlc3.gd`: OK.
- `tests/graphics.gd`: OK.
- Compilación Windows/Web: OK.
- Sin procesos Godot/Blender en segundo plano al cierre.
