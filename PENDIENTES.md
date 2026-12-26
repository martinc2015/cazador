# DLC3 Shooter ? benchmark y optimización (sin publicar)

Base: `b36b8c4` (solo DLC3). No se publicó nada.

## Avances de esta sesión (nuevos)

- **Benchmark funcional con GPU real (Etapa 1):** `tests/bench_shooter_silent.gd` corregido/reescrito.
  - Ejecuta con Vulkan real (no headless), ventana borderless sin foco y fuera de pantalla (no minimizada, para evitar throttling).
  - Log progresivo (`bench.log`), CSV progresivo por vista, capturas por vista.
  - Métricas: FPS promedio, 1% low (peor 1%), frame time avg/p95/p99, draw calls, primitives, GPU ms avg (RenderingServer), CPU ms avg (lógica proceso+_process), memoria estática MB, VRAM MB, objetos.
  - Vista `disparo` incluye ráfagas de efectos cada 8 frames para medir carga de FX.
- **Corrección de causa raíz del fallo anterior:** la corrida previa no generaba CSV porque se pasó `--script` después de `--` (argumento de usuario), no como script de Godot. Además el script se endureció con logs/guardado progresivo.
- **Optimización medida (Etapa 4 parcial):** precalentado de shaders/materiales de FX en `arcade_action.gd` (`_prewarm_fx()` al activar control, sin dejar entradas en pools para no romper tests). Elimina picos de compilación/creación en primeros disparos.

## Mediciones reales (RX 6600, Vulkan Forward+, 1920x1080, 900 peatones, 300 samples, 120 warmup, sin vsync)

### Alto (level 2) — con FX en disparo (`bench-dlc3-alto-fx2`)
| Vista | Avg FPS | 1% low FPS | Avg ms | P95 ms | P99 ms | Draw calls | Primitives | GPU ms | CPU ms | VRAM MB |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| inicio | 267.97 | 208.16 | 3.732 | 4.481 | 4.731 | 384 | 2,655,916 | 8.056 | 1.043 | 712.8 |
| cruce | 209.35 | 167.65 | 4.777 | 5.538 | 5.904 | 353 | 3,405,676 | 8.860 | 0.888 | 712.8 |
| lateral | 246.61 | 203.92 | 4.055 | 4.544 | 4.719 | 334 | 2,447,323 | 7.871 | 0.807 | 712.8 |
| disparo+FX | 156.84 | 135.00 | 6.376 | 7.106 | 7.245 | 403 | 4,481,447 | 10.570 | 0.927 | 712.8 |

### Ultra (level 3) — con FX en disparo (`bench-dlc3-ultra-fx2`)
| Vista | Avg FPS | 1% low FPS | Avg ms | P95 ms | P99 ms | Draw calls | Primitives | GPU ms | CPU ms | VRAM MB |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| inicio | 66.31 | 57.90 | 15.081 | 16.679 | 17.071 | 554 | 16,170,300 | 20.572 | 1.278 | 1193.9 |
| cruce | 41.31 | 39.12 | 24.210 | 25.141 | 25.323 | 616 | 35,179,760 | 29.562 | 1.204 | 1194.5 |
| lateral | 102.76 | 92.99 | 9.732 | 10.448 | 10.723 | 422 | 7,365,535 | 14.474 | 1.028 | 1194.5 |
| disparo+FX | 38.54 | 36.58 | 25.945 | 26.904 | 27.070 | 658 | 35,935,413 | 31.326 | 1.206 | 1194.5 |

## Comparación antes/después (misma sesión, mismo banco/script, Alto)

- Disparo+FX **antes de precalentar FX**: avg 159.61 FPS, 1% low 31.43 FPS, p99 7.053 ms (picos por primer uso de shaders/partículas).
- Disparo+FX **después de precalentar FX**: avg 156.84 FPS, 1% low 135.00 FPS, p99 7.245 ms.
- Resultado: microtirón de arranque de FX eliminado en la medición; 1% low de disparo muy por encima de 120 FPS.

## Cuellos de botella identificados (medidos)

- **Alto:** cumple objetivo (>120 FPS promedio y 1% low en todas las vistas medidas, incluyendo disparo+FX). Margen holgado. GPU ~7.9–10.6 ms.
- **Ultra:** limitado por GPU (GPU ms ~ frame ms, 14.5–31.3 ms). Costos principales: SSIL+SSR+niebla volumétrica+MSAA 8x+sombras altas+mayor LOD/distancia/primitivas (hasta 35.9M). CPU baja (~1.0–1.3 ms lógica).

## Verificación

- `tests/dlc3.gd`: OK.
- `tests/graphics.gd`: OK.
- Compilación local: Windows `.godot/shoot/release/JugarCazando.exe`, Web `.godot/shoot/preview/index.html`.

## Pendientes reales

- Ultra: optimizar sin sacrificar calidad innecesaria (evaluar ajustes de costo GPU: shadow atlas/SSR/volumetric quality) con medición antes/después.
- El banco mide CPU de lógica (`_physics/_process`) y GPU ms de viewport; no mide % CPU de sistema ni GPU % driver. Añadir muestreo externo de proceso si se requiere.
- Validar que la ventana offscreen/no-focus no recibe throttling del driver (los FPS altos en Alto sugieren render real, pero falta prueba comparativa controlada si se autoriza).
- Etapas pendientes solicitadas por usuario: modelos/texturas PBR/animaciones/físicas híbridas de personajes y mejora profunda de escenario (bloqueadas por falta de pipeline de assets/fuente).

No publicar sin autorización.
