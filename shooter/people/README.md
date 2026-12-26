# Catálogo MakeHuman de DLC3 — 40 perfiles

DLC3 conserva 900 peatones y usa 40 perfiles con tres LOD: veinte bases MakeHuman
refinadas y veinte variantes de geometría y apariencia. Los modelos originales
`assets/peatones/humano_00..19_*.res` y la paleta de los demás modos se conservan.
`Crowd.VARIANTS` sigue siendo 20 para esas rutas; `variant_count` pasa a 40 solo
cuando la ciudad activa `dlc3_models`.

## Cambios de arte

- Normales ponderadas por ángulo, con continuidad en costuras UV de una misma
  superficie y separación entre cuerpo, ropa, ojos y cabello.
- Refinamiento de mejillas/nariz, volumen de palma, silueta de pelo, ancho de
  hombros/cadera y pliegues leves de prendas. Los adjuntos siguen la deformación
  de cabeza. Las veinte variantes nuevas tienen cambios mayores de cara, silueta,
  volumen de cabello, edad de diseño y paleta de ropa; no son cuarenta conjuntos
  de ropa base diferentes.
- LOD cercano simplificado con Meshoptimizer 1.3.0, protegiendo rostro, manos y
  fronteras UV. La variante permisiva inicial produjo artefactos en costuras y
  se reemplazó por `LockBorder` en el LOD cercano.
- Los tres LOD suman, para todo el catálogo único: 868.386 / 207.962 / 39.116
  triángulos. Esto no es el conteo por cuadro, que depende de instancias y vistas.
- Atlas, mapas PBR y materiales se comparten. Los materiales distantes omiten
  microdetalle y movimientos secundarios costosos; conservan skinning, color,
  ropa y atributos. Los efectos de detalle se mantienen cerca.

## Animación y atributos

`walk.res` contiene 64 muestras IK × 40 perfiles, 15 huesos, textura de 45 × 2560.
Se reutiliza la IK existente de `scripts/humans.py`, sin ejecutar el generador
original ni descargar recursos. Se amplía a 64 muestras, se varía la energía y
se aumenta ligeramente la separación de hombros para despejar manos/prendas.
El apoyo se ajusta contra el calzado de cada geometría refinada. El stride filtrado
usa 65 filas por perfil, duplicando el cuadro cero al final de cada ciclo.

El shader tiene 32 muestras por defecto para los demás modos; DLC3 configura 64.
Los nuevos perfiles conservan el perfil base módulo 20 de cada peatón, incluida
la correspondencia de pelo corto, ropa, visibilidad abdominal, abdomen plano,
abdominales, piercing y tatuaje. No cambia la distribución de objetivos.
El parpadeo se deforma con el rostro y se conserva como CUSTOM0.

## Regeneración local

Requisitos ya usados: Python 3.12 con NumPy/SciPy, Node con Meshoptimizer 1.3.0
instalado en `C:/tmp`, Godot 4.7.2. Fuentes CC0 recuperadas en `C:/tmp`:
`0..19.gltf`, `.bin`, `*-blink.raw`, `*-5200.raw`, `*-980.raw`.
Su procedencia y preparación desde cero siguen en `ARTE_PEATONES.md`.

```powershell
python tools/build_dlc3_catalog.py C:/tmp .godot/dlc3-expansion/sources --count 20
& $godot --headless --audio-driver Dummy --path . --script tools/build_dlc3_resources.gd -- .godot/dlc3-expansion/sources shooter/people
# Validar la etapa 20 antes de ampliar:
python tools/build_dlc3_catalog.py C:/tmp .godot/dlc3-expansion/sources --count 40
& $godot --headless --audio-driver Dummy --path . --script tools/build_dlc3_resources.gd -- .godot/dlc3-expansion/sources shooter/people
python tests/run_headless_checks.py $godot .godot/dlc3-expansion/checks
```

El constructor reutiliza `pack_makehuman_glb.py` y `humanoid_converter.gd`, con
mapeo de huesos por nombre, UV2, CUSTOM0 y LOD reales. El conversor acepta
style 0..39. Fabric `-1` conserva las superficies del atlas; `0..6` asigna una
superficie uniforme para diagnósticos. No retargetea rigs arbitrarios.

## Capturas y GPU sin escritorio

`tests/run_isolated_render.py` crea un escritorio privado de Windows y nunca lo
activa. No inyecta entradas ni cambia el foco; el juego usa audio Dummy.
Requiere pywin32 y el ejecutable Godot sin consola. No usar benchmarks GPU en
paralelo con exportaciones, galerías ni otras pruebas pesadas.

```powershell
python tests/run_isolated_render.py $godotGui --path . --audio-driver Dummy --position -3200,-3200 --script res://tests/dlc3_gallery.gd -- .godot/dlc3-expansion/review expanded
python tests/run_isolated_render.py $godotGui --path . --disable-vsync --audio-driver Dummy --position -3200,-3200 --resolution 1920x1080 --script res://tests/bench_shooter_silent.gd -- --output .godot/dlc3-expansion/bench --quality 2 --samples 600 --warmup 300 --seed 1020 --live
```

Repetir el benchmark con `--quality 3` para Ultra. `--live` usa la física normal
a 60 Hz y disparos a la cadencia real; sin ese argumento se fuerza un tick de
multitud por cuadro para el stress determinista. Se mide el intervalo COMPLETO
entre `frame_post_draw`, incluidos CPU y GPU. El antiguo intervalo que contaba
solo la espera de render sobreestimaba FPS. Los FX se calientan durante warmup;
la estabilidad de la primera activación se atiende con la reserva/prewarm del juego.
Se guardan CSV agregado, intervalos por cuadro, adaptador, escala y capturas.

Las capturas `mid`/`far` amplían las mallas para diagnosticar simplificación;
`mid_distance`/`far_distance` muestran distancias de 16 y 38 metros en perspectiva.
La galería ordena cada grupo de derecha a izquierda: base par, base impar,
variante par +20, variante impar +20. Las escenas de parpadeo sincronizan el cierre.

La prueba web sigue disponible sin ventana ni sonido:
`python tests/web_dlc3_smoke.py .godot/dlc3-expansion/web`.
Usa Chromium headless/SwiftShader; sirve para compatibilidad, no para medir RX 6600.
Capturas representativas y métricas verificadas: `tests/evidence/dlc3_40/`.
