# DLC3 Shooter ? personajes 3D (pipeline iniciado, sin publicar)

Base: `6bc3ecf` (solo DLC3). No se publicó nada.

## Avances de esta sesión (nuevos)

- **Blender portable descargado (oficial, CLI):** `blender-4.2.23-windows-x64.zip` desde `download.blender.org` en temp local (`C:\Users\castr\AppData\Local\Temp\opencode\...`). Uso por CLI (`--background --python`), sin GUI.
- **MakeHuman:** no instalado (paquete complejo GUI). Alternativa: pipeline procedural libre en Blender Python + assets CC0.
- **Pipeline automatizado iniciado:** `tools/generate_humanoid.py` genera GLB humanoide base por CLI (probado, exporta GLB). `tools/README.md` documenta uso y limitaciones.
- **Sin regresión:** `tests/dlc3.gd` OK.

## No completado (pendiente real)

- Geometría real final (rostros/manos/cabello/cuerpos) integrada al juego: no.
- 40 perfiles visualmente diferenciados integrados: no.
- Variedad vestimentas/peinados/complexiones/rasgos en assets integrados: no.
- Materiales PBR específicos piel/cabello/ropa aplicados a modelos nuevos: no.
- Nuevas animaciones caminata/carrera/cuerpo: no.
- 3 LOD por modelo integrados: no.
- Integración con formato actual (UV2 bone indices, CUSTOM0, walk/stride textures, MultiMesh): pendiente (bloqueo técnico principal).
- Capturas comparativas y benchmark de impacto: no.

## Rendimiento/meta
- 900 peatones y objetivo 120 FPS Alto: conservar (sin cambio de runtime en esta sesión).

No publicar sin autorización.
