# DLC3 Shooter ? benchmark validado y optimización Ultra (sin publicar)

Base: `d5f8d0a` (solo DLC3). No se publicó nada.

## Avances de esta sesión (nuevos)

- **Benchmark validado (Etapa 1):**
  - `tests/bench_shooter_silent.gd` ahora mide por `RenderingServer.frame_post_draw` (confirma cuadro renderizado), usa seed fija (`--seed 1020`) para rutas reproducibles, y expone overrides A/B (`--no-ssil/--no-ssr/--no-volfog/--msaa/--shadow-atlas`).
  - Reporta: avg FPS, 1% low, avg frame ms, p95/p99, draw calls, primitives, GPU ms avg, CPU render ms avg (RenderingServer), CPU lógica ms avg, memoria estática, VRAM, objetos. CSV/log progresivo.
  - Discrepancia FPS/frame/GPU ms: GPU ms (tiempo GPU reportado por viewport) puede ser mayor que el wall-clock entre `frame_post_draw` por pipeline/medición asíncrona; la referencia de fluidez usada es frame time/1% low/FPS de cuadros renderizados. No se inventan métricas.
  - Comparación offscreen vs visible: no ejecutada (abrir ventana visible interferiría escritorio; AGENTS). El banco usa ventana borderless no-focus fuera de pantalla, no minimizada.

- **Optimización Ultra (Etapa 4):** ajuste de perfil Ultra en `graphics.gd` (sigue siendo Ultra, no copia de Alto): shadow atlas 8192→4096, shadow range 176→144, LOD 20/48/112→16/42/96. Mantiene SSIL+SSR+niebla volumétrica+MSAA 8x+mip -0.45+mayor rango que Alto.
- **Precalentado FX:** conservado (`arcade_action.gd`).

## A/B Ultra (RX 6600, 1080p, 900 peatones, seed 1020, 120 samples, 60 warmup)

Base Ultra anterior (nuevo método, seed 1020): inicio 66.3/61.2, cruce 40.4/37.5, lateral 82.8/76.2, disparo 35.8/34.0 (avg/1%low).
- `--no-ssil`: sin mejora clara en vistas pesadas (ruido/escena); no principal.
- `--no-ssr`: mejora fuerte en lateral/inicio, poco en cruce/disparo.
- `--no-volfog`: mejora moderada.
- `--msaa 4`: mejora moderada.
- `--shadow-atlas 4096`: ahorro VRAM, mejora pequeña.
- Combinado no-SSIL/SSR/volfog: ayuda, pero cruce/disparo siguen ~47/38 FPS avg (cuello principal = primitivas/LOD/sombras/distancia).
- Ajuste final (4096 atlas + 144 range + LOD 16/42/96, manteniendo SSIL/SSR/volfog/MSAA8x): mejor salto real.

## Mediciones finales (mismo banco)

### Alto (level 2) — cumple objetivo
| Vista | Avg FPS | 1% low | P99 ms | Draw calls | Primitives | GPU ms | VRAM |
|---|---:|---:|---:|---:|---:|---:|---:|
| inicio | 263.07 | 211.28 | 4.68 | 381 | 2,486,285 | 7.98 | 712.8 MB |
| cruce | 219.30 | 184.74 | 5.34 | 347 | 2,714,573 | 8.62 | 712.8 MB |
| lateral | 264.63 | 220.65 | 4.53 | 336 | 1,655,431 | 7.57 | 712.8 MB |
| disparo+FX | 157.33 | 142.27 | 6.99 | 397 | 3,813,736 | 10.54 | 712.9 MB |

### Ultra (level 3) — mejorado, aún limitado por GPU en cruce/disparo
| Vista | Avg FPS | 1% low | P99 ms | Draw calls | Primitives | GPU ms | VRAM |
|---|---:|---:|---:|---:|---:|---:|---:|
| inicio | 98.98 | 85.95 | 11.47 | 507 | 10,019,431 | 14.95 | 998.9 MB |
| cruce | 53.25 | 48.62 | 20.53 | 567 | 25,541,516 | 23.67 | 999.5 MB |
| lateral | 115.83 | 101.50 | 9.72 | 381 | 4,915,248 | 13.38 | 999.5 MB |
| disparo+FX | 57.03 | 51.34 | 19.16 | 590 | 22,585,195 | 22.40 | 999.6 MB |

## Comparación antes/después (Ultra, mismo banco/seed)
- cruce: 40.40/37.51 → 53.25/48.62 (+31.8% avg, +29.6% 1% low)
- disparo+FX: 35.83/34.00 → 57.03/51.34 (+59.2% avg, +51.0% 1% low)
- lateral: 82.80/76.16 → 115.83/101.50 (+39.9% avg)
- inicio: 66.33/61.22 → 98.98/85.95 (+49.2% avg)
- VRAM Ultra: ~1194 MB → ~999.5 MB.

## Estado vs objetivo
- Alto 120 FPS estable: **cumple** (mínimo 1% low medido 142.27).
- Ultra >=60 FPS estables: **parcial** (lateral/inicio OK; cruce 48.6 y disparo 51.3 1% low, cerca pero bajo 60).
- 900 peatones: conservados.

## Pendientes reales
- Para cruzar 60 estable en cruce/disparo Ultra sin volverlo “Alto”: probar reducción MSAA 8x→4x solo en Ultra (medido aparte: mejora fuerte, pero acerca MSAA a Alto), o ajustar SSR/volumetric con menor impacto visual.
- Añadir muestreo externo CPU/GPU de proceso (no solo métricas internas Godot).
- No hay comparación offscreen/visible validada.

No publicar sin autorización.
