# Piloto MakeHuman de DLC3

Perfil 0 del catálogo existente, derivado de los intermedios CC0 MakeHuman ya
documentados en `ARTE_PEATONES.md`. No es el humano de primitivas de Blender.
Las normales ponderadas por ángulo revisan el sombreado de la topología irregular
sin añadir geometría. Las costuras UV se suavizan dentro de cada tipo de tela;
las fronteras entre tipos se mantienen. Anatomía, prendas, atlas, atributos y
pivotes siguen siendo los del perfil 0. La marcha y el parpadeo se conservan.

Solo `game_mode == "dlc3"` habilita estos recursos. Hay fallback por recurso
al modelo original. Los otros 19 perfiles mantienen sus mallas originales.
No se agregan materiales, lotes ni animadores por instancia.

| LOD | Vértices | Triángulos | Bytes `.res` |
| --- | ---: | ---: | ---: |
| cerca | 18.328 | 31.098 | 610.392 |
| medio | 3.565 | 5.199 | 114.845 |
| lejos | 823 | 979 | 25.553 |

## Reproducir sin descargar ni regenerar los demás perfiles

Los intermedios recuperados están en `C:/tmp`: `0.gltf`, `0.bin`,
`0-blink.raw`, `0-5200.raw`, `0-980.raw`. Fueron producidos por
`scripts/humans.py` y `scripts/lod.mjs`; su procedencia/licencia y la preparación
desde cero están en `ARTE_PEATONES.md`. El empaquetador no modifica esos archivos.
Requiere Python con NumPy; el conversor requiere Godot 4.

```powershell
python tools/pack_makehuman_glb.py C:/tmp 0 .godot/dlc3-conversion/makehuman_00.glb
& $godot --headless --audio-driver Dummy --path . --script tools/convert_humanoid.gd -- .godot/dlc3-conversion/makehuman_00.glb 0 -1 .godot/dlc3-conversion/pilot
& $godot --headless --audio-driver Dummy --path . --script tests/humanoid_conversion.gd -- .godot/dlc3-conversion/pilot
```

Tras validar los recursos, copiarlos a esta carpeta. El último argumento del
conversor es una carpeta (`res://`, `user://` o ruta de disco). Fabric `-1`
lee las superficies originales en UV2; `0..6` asigna una superficie uniforme,
útil para diagnósticos sin atlas por parte. Style acepta `0..19`.

El GLB debe contener tres mallas skinned con sufijos `_cerca`, `_medio`, `_lejos`,
transform local aplicado, UV, normales y los quince huesos canónicos. Se aceptan
cuatro u ocho influencias por vértice; se conservan y normalizan las dos mayores.
El orden se obtiene del Skin y los nombres del Skeleton3D, nunca se presupone.
El morph opcional `blink` se guarda como desplazamiento relativo en CUSTOM0.
No se conservan materiales/texturas del GLB: el runtime usa el atlas compartido.
El conversor no reconstruye UV de atlas ni retargetea una paleta a otros pivotes.

`tests/humanoid_conversion.gd` compara el piloto contra los recursos originales,
incluye geometría/UV/winding/blink, pesos con tolerancia de una unidad de
cuantización y las 32 poses con un máximo permitido de 1 mm (medido: 0,544 mm).
El GLB procedural de `tools/generate_rigged_humanoid.py` convierte como diagnóstico,
pero necesita otra paleta y revisión de malla; no se integra al juego.

## Verificación del navegador sin escritorio

```powershell
python tests/web_dlc3_smoke.py .godot/dlc3-conversion/web
```

El argumento debe ser una exportación local Web ya generada. Requiere Playwright
y Chromium instalados. Usa un servidor loopback temporal, Chromium headless,
SwiftShader y audio silenciado. Recorre menú → DLC3 y guarda una captura junto
a la carpeta exportada. Reconoce explícitamente la advertencia de occlusion
culling de la plantilla Web. No mide FPS de GPU real.
