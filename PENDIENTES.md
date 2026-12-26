# DLC3 Shooter ? cierre etapa personajes (sin publicar)

Base: `011735d` (solo DLC3). No se publicó nada.

## Integrado en esta etapa

- Pipeline Blender CLI (portable oficial) en temp: generación GLB rigged (`tools/generate_rigged_humanoid.py`) y conversor base al formato del juego (`tools/convert_humanoid.gd`, UV2/CUSTOM0/LOD).
- No se reemplazaron modelos existentes: se conservaron los 40 perfiles/900 peatones originales por estabilidad.

## Intento de integración (no completado)

- La conversión GLB→`.res` del prototipo no completó exitosamente (ejecución headless de Godot no produjo salida y fue terminada). No se integró personaje nuevo en runtime.
- Por lo tanto no se validaron en juego texturas/animaciones/proporciones/LODs del modelo nuevo ni se generaron variantes hasta 40.

## Rendimiento

- Sin cambios de runtime respecto al estado estable previo. Objetivo Alto 120 FPS ya medido previamente (cumple). Ultra parcial según mediciones previas.
- No se ejecutó benchmark nuevo porque no hubo integración visual nueva en runtime.

## Verificación

- `tests/dlc3.gd`: OK.
- `tests/graphics.gd`: OK.
- Windows/Web compilados localmente.

## Pendientes reales

- Hacer funcionar `tools/convert_humanoid.gd` (import GLB/ImporterMesh/orden de huesos) y validar un prototipo dentro del DLC3.
- Compatibilizar rig/animación con `walk.res`/`stride.res` o regenerar paleta de animación.
- Luego escalar a 40 perfiles, mantener 900 peatones y re-benchmarkear Alto/Ultra.

No publicar sin autorización.
