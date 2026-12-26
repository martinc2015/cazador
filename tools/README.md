# Pipeline de personajes (DLC3)

Base automatizada (Blender CLI, sin GUI):

- `tools/generate_humanoid.py`: genera un humanoide base en GLB.
  Ejemplo:
  `blender.exe --background --python tools/generate_humanoid.py -- --out out.glb --seed 1 --height 1.72 --build 0.5`

Estado:
- Genera malla base procedural (GLB). 
- Pendiente: rig compatible con el formato del juego (UV2 bone indices + CUSTOM0), bake de animación a textura walk/stride, LODs cerca/medio/lejos, materiales PBR por parte (piel/cabello/ropa) y conversión a `.res` Godot.

Nota: los personajes actuales usan skinning manual en shader con `walk.res`/`stride.res` y codificación de huesos en UV2; el reemplazo requiere compatibilizar ese formato.
