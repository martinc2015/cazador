# DLC3 Shooter · corte del 26/12/2026

Trabajo detenido por pedido del usuario. Base previa `ba7c1fd` (1.047). No se publicó nada. El commit de avance es local. Quedaron fuera los archivos del usuario que ya estaban modificados o sin seguimiento al inicio.

## Avance guardado

- `city.gd` y `shooter/district.gd` incorporan una capa visual de DLC3 separada de las rutas y las colisiones. Hay fachadas, balcones, vidrieras con profundidad, vegetación animada, cielo, iluminación, oclusores y pavimento con relieve y rugosidad. `scripts/bake_shooter.gd` genera `shooter/mineral.res`.
- `arcade_blaster.gd`, `arcade_action.gd`, `shooter/prop.gd` y shaders reemplazan el dibujo por un arma 3D con guante y manga, retroceso, destello, luz, humo, casquillos, impactos y manchas. HUD actualizado en DLC3.
- `people.gdshader` y `crowd.gd` conservan los 900 peatones, 20 perfiles y animación esquelética. Se trabajó en piel, ojos, pelo, tela, articulaciones, reacciones, interpolación de poses, visibilidad y muestreo de rutas lejanas.
- `graphics.gd` y `graphics_options.gd` incorporan Ultra (F2, tecla 4). En DLC3 Forward+ agrega SSIL, SSR y niebla volumétrica. Se modificó la carga diferida web en `scripts/split_pck.mjs`.
- El agente independiente `revisor` completó dos revisiones de solo lectura. Confirmó mejoras visibles y detectó luz de boca desplazada, metal quemado, contador recortado, vincha sobre ojos y carteles tapados. Se hicieron correcciones y falta su revisión final.

## Evidencia local

Conservar `.godot/shoot/` sin limpiar la caché. Es un directorio ignorado por Git en esta máquina. Incluye `run.py` (lanza Godot en escritorio Win32 aislado con audio Dummy), `base/`, `next/`, ejecutables de medición, registros, PNG y CSV. El banco de pruebas versionado es `tests/bench_shooter.gd`. Las copias de ensayo usan semilla 1020. Los ejecutables de medición arrancan en el banco de pruebas y no son entregables.

- RX 6600, Ryzen 7 5800X, Godot 4.7.2 Windows release Vulkan Forward+, 1920 × 1080 nativos sin VSync. `preHD/` y `preWarm/` tienen las cuatro vistas originales y 1000 cuadros por tramo (0, 3, 1) tras 180 de calentamiento. Hubo una pausa de 1,214 s en preHD, conservar ambas corridas. Descartar pre1 por resolución incorrecta.
- `city/`, `prop/` y `second/` son etapas intermedias. `second/` midió 520 cuadros por tramo antes de los últimos cambios. `ultra/view0.png` a `view5.png` muestran el último estado, incluidos disparo y efectos. Ultra no tiene medición final de FPS.
- La última ejecución de `tests/dlc3.gd` en headless dio OK. Se exportó y preparó una Web preliminar en `.godot/shoot/preview/` con metadatos de la base. Todavía no se ejecutó en navegador. No hay exportación final de Windows.

## Punto exacto para retomar

1. Empezar probando la Web preliminar por HTTP local en Chromium sin ventana y silenciado, en escritorio y emulación táctil. Revisar consola, WebGL, carga diferida del distrito, texturas de poses RGBAH, perfiles, disparo, pausa y regreso al menú. Verificar si la cámara o el arma se recortan en móvil.
2. Revisar la última optimización de `crowd.gd` (tiempo diferido, tangentes, culling y sombras), transiciones y caídas. Completar detalle de jardineras, guante y cara, confirmar persistencia y aspecto de sangre, destello y casquillos. Comprobar que los cambios compartidos no alteren el juego base ni otros DLC. Correr regresiones de gráficos, rutas, reacciones, controles y modos en segundo plano.
3. Para medir el último Alto usar `python .godot/shoot/run.py finalAlto 2 1000` desde la raíz en esta máquina. Repetir en caliente. Comparar con preWarm y preHD, mismas vistas y condiciones. Calcular FPS por tiempo total, 1 % low por media del 1 % de cuadros más lentos, CPU/GPU, draw calls, VRAM y pico RSS. Aún no está acreditado el objetivo de 120 FPS estables. Pedir revisión independiente final y corregir lo necesario.
4. Regenerar `build_info.json` mediante `python scripts/stamp_version.py` con el commit correspondiente. Exportar Windows y Web desde el proyecto real a destinos locales separados de docs, preparar la Web con `node scripts/prepare_web.mjs <directorio>`, validar ambas y entregar comparativas e informe. No publicar sin autorización.
