# DLC3 Shooter ? etapa gráfica (parcial, sin publicar)

Base: `dd75383` (solo DLC3). No se publicó nada.

## Avances de esta sesión (nuevos)

- **Pipeline de assets (sin Blender/MakeHuman):** Python+Pillow+numpy disponible. No hay Blender/MakeHuman instalados. Se generaron assets por script reproducible.
- **Nuevos recursos gráficos (personajes, PBR):** generados `assets/peatones/atlas_normal.webp`, `assets/peatones/atlas_roughness.webp`, `assets/peatones/atlas_pbr.webp` (derivados procedurales desde atlas, no upscale). Integrados en `people.gdshader` + `crowd.gd` + `graphics.gd` (normal/roughness/albedo PBR activo en High/Ultra cuando existen).
- **Nuevos recursos gráficos (ciudad/materiales):** generados `shooter/wall_normal.png` y `shooter/wall_roughness.png` (base procedural). Integración visual completa en materiales de ciudad pendiente.
- **Benchmark/rendimiento:** se conservan mediciones y optimizaciones previas (Alto cumple 120 FPS estable; Ultra mejorado pero parcial en 60 estable en cruce/disparo).

## No completado (bloqueo/pendiente real)

- Modelos 3D fuente (rostros/manos/cabello/proporciones) rehechos: no (sin MakeHuman/Blender/fuentes).
- PBR completo por material (piel/ropa/cabello separados, albedo/normal/roughness dedicados): parcial (mapas globales generados).
- Variedad de rostros/cuerpos/peinados/vestimentas en assets: no.
- Nuevas animaciones locomoción/cuerpo: no.
- Físicas híbridas cercanos: no.
- Ciudad profundamente rehecha (fachadas/calles/veredas/vegetación/mobiliario): no.
- Capturas comparativas antes/después: pendientes.

## Verificación

- `tests/dlc3.gd`: OK.
- `tests/graphics.gd`: OK.
- Windows/Web compilados localmente.

No publicar sin autorización.
