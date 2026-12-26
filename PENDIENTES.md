# Git — Integración de la versión 1.063 en main

Los avances funcionales, incluido `9f51a7d`, se integraron en main mediante
fast-forward, conservando el historial. AGENTS.md establece permanentemente
trabajar sobre main, guardar avances funcionales mediante commit y push a main,
no crear ramas alternativas ni de respaldo, no subir cambios que no funcionen,
preservar cambios existentes y nunca utilizar force push.

Se conserva la aprobación de las 13 pruebas. Por instrucción del usuario, esta
etapa se limita a ordenar Git y respaldar la integración: no se ejecutan nuevas
pruebas ni auditorías adicionales y no se espera el fin de la publicación.
El push a main está autorizado y deja correr el workflow automático. La rama
backup/dlc3-v1.062-final-review se elimina una vez aceptado el push de integración.
Los cambios ajenos preexistentes se preservan fuera de este commit.

Las instrucciones anteriores sobre trabajar o respaldar en una rama alternativa
quedan como historial y están reemplazadas por las reglas actuales de AGENTS.md.
No se implementan funcionalidades ni optimizaciones nuevas.

---

## Historial anterior a la integración en main

# DLC3 — Corrección exclusiva de hitboxes 32/64 (desde `85de795`)

**Bloqueo de la revisión anterior resuelto: 13/13 comprobaciones pasan.** La
corrección se limita al muestreo de poses de colisión en `pedestrian_sight.gd`.
Este apartado reemplaza el estado «NO aprobado» por la regresión 32/64 que figura
más abajo; los antecedentes y las evidencias del fallo se conservan como historial.
No se publica ni se modifica main.

## Cambio exacto

- El avance de fase, el inicio de las filas de cada perfil y la interpolación
  circular usan `crowd.frame_count` en lugar del 32 fijo: **64 en DLC3**, **32 en
  los demás modos**. El último cuadro interpola con el primero del mismo perfil.
- La fase de postura se normaliza al ciclo completo para las 64 muestras. El
  cálculo numérico anterior de 32 muestras se conserva para los demás DLC.
- No se modifican hitboxes/cápsulas, zonas, daño, letalidad, reglas de reacción,
  gráficos, shaders, modelos, paletas, animaciones, recursos ni ajustes de calidad
  o rendimiento. Se mantienen 40 perfiles, tres LOD y 900 peatones en DLC3.

## Verificación efectuada

- `tests/reactions.gd`: **OK**. Pasan «Zona de pie detectada» y «Pie: colapsa en el
  acto», las auditorías de clasificación/lados y las **200 caídas consolidadas**.
  No se alteró esta prueba para obtener el resultado.
- Nueva prueba `tests/hitbox_animation_sync.gd`: **64.800 comparaciones**, todos
  los perfiles y los 15 huesos de rigs de 32/64 muestras; nueve fases, incluida
  la interpolación de cierre, marcha normal, fase acumulada, reacción y caída
  congelada con código empaquetado. Diferencia numérica máxima de muestreo de
  paleta: **2,4031×10⁻⁷ m**, frente a tolerancia de 2×10⁻⁶ m. No es una afirmación
  de coincidencia exacta entre cápsulas y cada píxel de la superficie deformada.
- `tests/run_headless_checks.py` ejecuta ahora la batería completa, incluida
  reactions, para no omitir nuevamente esta regresión. **13/13 OK**, sin errores
  GDScript: humanoid_conversion, dlc3_catalog, hitbox_animation_sync, dlc3,
  reactions, graphics, dlc, menu_smoke, smoke, controles (`--partida`), navigation,
  detection y skins_gallery.
- Los tests de DLC/DLC2, menú, controles, navegación, detección y la comparación
  de todos los rigs de 32 muestras pasan. No se detectaron efectos sobre los otros
  DLC en estas comprobaciones. Los recursos originales permanecen intactos.
- Exportaciones locales Windows y Web: **OK**. `reactions.gd` pasa contra el PCK
  Windows corregido; la prueba de sincronización de paletas pasa contra Web PCK.
  El smoke del navegador llega de menú a DLC3/ciudad_lista sin excepciones JS ni
  errores GDScript. Se mantiene la advertencia conocida de occlusion culling de
  la plantilla Web. Chromium headless/SwiftShader no es un benchmark RX 6600.
- Todo se ejecutó en segundo plano, sin ventana visible, audio Dummy o navegador
  silenciado, sin controlar el escritorio.

Evidencia de la corrección: `tests/evidence/dlc3_40/hitbox_fix/` (13 logs, pruebas
contra paquetes y `report.json`). Logs y paquetes locales de esta tarea:
`.godot/dlc3-hitbox-sync/`, ignorados por Git. Se mantiene el versionado automático
para identificar el commit correctivo en las metadata de Windows y Web.

## Pendientes que NO se abordaron en esta tarea

- No se midieron FPS nuevos ni se hicieron optimizaciones. Los benchmarks RX 6600
  anteriores siguen como antecedentes: Alto tiene 1% low de 116,86/117,92 FPS en
  cruce/disparo; el margen de 120 estables continúa pendiente. Ultra superó 60 en
  las condiciones ya documentadas. No se presentan esas cifras como una medición
  nueva de este cambio.
- Se conservan los pendientes de tarjetas de cabello, bordes de prendas, revisión
  visual de detalle y sesiones largas. Ninguno se modificó para corregir este bug.
- Guardar y continuar únicamente en **backup/dlc3-v1.062-final-review**. El workflow
  de publicación sigue limitado a push sobre main; no se cambia ni se activa.
- Los archivos ajenos preexistentes de audio, imágenes y UIDs no se incluyen en
  el commit de esta corrección. El resultado del push se verifica contra la
  referencia remota después de crear el commit.

---

## Historial: revisión que detectó el desacople, ya corregido arriba

# DLC3 1.062 — Revisión final sobre `3b2a82b` (26/12/2026)

**Resultado: respaldo de desarrollo; NO aprobado para publicar.** Se encontró una
regresión reproducible en impactos al pie y una desincronización entre las poses
visuales y las usadas por los hitboxes. Esta revisión no modifica código de juego,
modelos, shaders, animaciones, materiales ni ajustes de rendimiento. Los resultados
siguientes reemplazan las conclusiones anteriores cuando difieran.

## Regresión confirmada y pendiente prioritario

- `tests/reactions.gd` falla dos veces en 1.062 con **«Zona de pie detectada»** y
  **«Pie: colapsa en el acto»**. Se reproduce también contra el PCK Windows exportado.
- El mismo test pasa en una copia aislada del commit `51d27fc`, anterior a la
  ampliación a 40 perfiles y 64 muestras. El test y `pedestrian_sight.gd` no cambiaron
  entre ambos commits: no es un fallo antiguo ya presente en ese punto de partida.
- El render de DLC3 usa `crowd.frame_count == 64`, pero `pedestrian_sight.gd:34-37`
  conserva `phase_frac*32`, `type*32` y `%32`. Los hitboxes leen otra fase y, para
  varios perfiles, filas de otro rig dentro de la paleta nueva. Por tanto, no se
  puede afirmar que la integración de animación e impactos esté completa.
- Una sonda de lectura, fase 0,25 y perfiles 0/1/19/20/39, comparó el muestreo CPU
  con las filas de 64 muestras correspondientes: diferencia máxima de **0,438539 m
  en espacio de modelo** para el punto del pie probado. No es un máximo de todas
  las fases ni de todos los puntos del cuerpo.
- El audit interno de clasificación y sus 200 caídas consolidadas pasa, pero eso
  no valida la correspondencia con la pose visual: comparte el mismo muestreo CPU.
- **No se corrigió ni se relajó la prueba**, respetando el pedido de revisión sin
  nuevas mejoras. Próxima tarea: sincronizar el muestreo CPU con la paleta efectiva
  conservando 32 muestras en los otros modos, y volver a validar impactos, zonas,
  lados, caídas, 40 perfiles y ambas plataformas antes de publicar.

Evidencia reproducible: `tests/evidence/dlc3_40/final_review/`, con los logs del
fallo, repetición, PCK Windows, baseline 51d27fc y sonda numérica. El archivo
`hitbox_sampling_probe.gd.txt` puede copiarse a `.godot/` como `.gd` para repetir
la lectura sin cambiar el juego. `report.json` resume las comprobaciones.

## Comprobaciones realizadas en esta revisión

- Leído `AGENTS.md`. Pruebas headless con audio Dummy, sin ventana visible, sin
  controlar el escritorio. Navegador Chromium headless con audio silenciado.
- **11 pruebas de fuente pasan:** humanoid_conversion, dlc3_catalog, dlc3, graphics,
  dlc, menu_smoke, smoke, controles (`--partida`), navigation, detection y
  skins_gallery. **Una prueba falla:** reactions, con las dos aserciones indicadas.
- Catálogo: **40 perfiles / 120 mallas / tres LOD / 900 peatones**, paleta de 64
  muestras, stride y atributos verificados por las pruebas existentes. No se
  regeneraron los modelos ni se repitió el desarrollo del conversor GLB → `.res`.
- Otros DLC: tests funcionales de DLC/DLC2, menú, controles, navegación y detección
  pasan. Los recursos originales de `assets/peatones`, `graphics.gd` y las escenas
  base no cambiaron respecto de 51d27fc; los valores por defecto siguen siendo
  **20 perfiles / 32 muestras / 60 lotes**. No se detectaron regresiones allí dentro
  de estas comprobaciones; no se afirma una comparación visual exhaustiva.
- Paquetes Windows y Web existentes en `.godot/dlc3-expansion/`: ambas metadata
  coinciden exactamente con `build_info.json`: **1.062**, autor **martinc2015**,
  código **3b2a82b9d321533fa8b8af1e549ae31fa52acd05**, fecha **26/12/2026 - 20:19 hs**.
  Ambos PCK cargan sus 120 mallas y el catálogo 40/64. La prueba básica de DLC3
  pasa contra Windows PCK; la ampliada de reacciones falla como se documenta arriba.
- Web runtime: menú → DLC3 → ciudad_lista, **OK**, sin errores GDScript ni
  excepciones JS. Se registra la advertencia conocida de la plantilla Web sobre
  occlusion culling deshabilitado. SwiftShader no mide rendimiento de la RX 6600.
- Revisadas las capturas archivadas de rostros y la captura actual del smoke Web.
  Persisten las limitaciones ya documentadas de tarjetas de cabello, bordes de
  prendas y pérdida de rasgos si se amplía artificialmente el LOD lejano.
- La revisión conserva los paquetes originales y su metadata: el nuevo commit
  documenta el análisis, no reconstruye ni cambia el contenido jugable de 1.062.

## Benchmarks reales guardados, auditados sin una nueva medición GPU

Se recalcularon promedio y 1% low desde los **600 registros por vista**, para las
cuatro vistas en Alto y Ultra; coinciden con los CSV agregados dentro del redondeo.
Condiciones originales: RX 6600, Godot 4.7.2, Vulkan Forward+, **1920×1080 nativo**,
escala 1.0, VSync off, 900 peatones, seed 1020, 300 warmup/vista, física live a 60 Hz,
FX calentados y cadencia STEP=0.115. No se ejecutaron benchmarks nuevos en esta
revisión ni se reutilizaron los FPS sobreestimados del antiguo método de espera.

| Perfil | Vista | FPS promedio | 1% low | P99 ms |
| --- | --- | ---: | ---: | ---: |
| Alto | inicio | 149.75 | 125.04 | 7.547 |
| Alto | cruce | 153.25 | 116.86 | 7.342 |
| Alto | lateral | 196.15 | 159.98 | 6.019 |
| Alto | disparo | 132.59 | 117.92 | 8.360 |
| Ultra | inicio | 101.71 | 77.61 | 12.279 |
| Ultra | cruce | 94.79 | 80.77 | 11.448 |
| Ultra | lateral | 97.37 | 90.61 | 10.941 |
| Ultra | disparo | 84.36 | 77.97 | 12.600 |

Ultra cumple 60 FPS incluso en 1% low en las vistas medidas. **Alto no cumple
120 FPS estrictamente estables:** cruce/disparo tienen 1% low de 116,86/117,92.
Este pendiente se mantiene; los promedios superiores a 120 no lo eliminan.
Los CSV stress baseline/intermedios no son un A/B directo de los live finales.

## Estado de Git y continuidad

- Código revisado: `3b2a82b`; implementación principal: `5ae079b`, sobre `51d27fc`.
- Destino autorizado del respaldo: **origin/backup/dlc3-v1.062-final-review**.
  Se comprobó que el único workflow publica por push a `main`, y que el job exige
  `github.ref == 'refs/heads/main'`. No se cambia el workflow ni se publica a main.
- El commit de revisión se marca `[same version]`: conserva la versión 1.062 con
  el mecanismo existente. Se guardan solo esta documentación y la evidencia de
  revisión; no se incluyen cambios ajenos de audio, imágenes ni UIDs preexistentes.
- El resultado del push y el hash final se verifican después del commit mediante
  la referencia remota. No se registra anticipadamente un push como exitoso.
- La copia temporal de 51d27fc se utilizó únicamente para comparación. No modifica
  el checkout de desarrollo ni los recursos compartidos.

**Orden para retomar:** 1) resolver el desacople hitbox 32/64 y poner reactions en
verde; 2) repetir la validación completa de Windows/Web; 3) atender el margen de
rendimiento pendiente en Alto; 4) continuar el pulido visual ya documentado.
No publicar ni integrar esta revisión a main antes de resolver el bloqueo.

---

## Historial de implementación anterior a esta revisión

Estado local, sin publicar ni hacer push. Esta secci?n reemplaza los pendientes
anteriores; se conserva el historial debajo para no repetir trabajo resuelto.

## Integrado y validado

- Se reutiliz? el conversor GLB ? `.res` existente. Solo se ampli? su rango de
  perfil a 0..39 y el packer admite una deformaci?n opcional de geometr?a.
- Ampliaci?n por etapas: primero 20 perfiles refinados con galer?a y benchmark,
  luego **40 perfiles diferenciados**, tres LOD y **900 peatones**. Son veinte
  bases CC0 MakeHuman y veinte variantes geom?tricas/de apariencia; no cuarenta
  prendas base distintas. Mejoras de cara, manos, cabello, silueta, ropa y normales
  se aplican al cat?logo completo. Se mantienen atlas/PBR compartidos.
- LOD con Meshoptimizer existente, protegiendo rostro/manos/UV cerca. Se corrigi?
  el artefacto de costuras de la variante permisiva inicial usando LockBorder.
  Tri?ngulos de todo el cat?logo ?nico: **868.386 / 207.962 / 39.116**. Recursos
  de malla+paleta: 24.623.374 bytes; no son tri?ngulos por cuadro ni VRAM total.
- Marcha: **64 muestras IK** por perfil, energ?a diferenciada, m?s separaci?n de
  hombros/manos y apoyo ajustado al calzado. Se reutilizan las funciones IK puras
  de humans.py, sin volver a descargar/generar los originales. Textura 45?2560;
  stride con 65 filas por perfil y cierre del bucle verificado. Las pruebas de
  40?64 poses dan apoyo del calzado entre **?0,023 mm y +4,881 mm** tras LOD/pesos.
- CUSTOM0 conserva parpadeo y acompa?a la nueva forma de la cara. La galer?a
  sincroniza el cierre para verificar p?rpados y pesta?as.
- Los nuevos perfiles conservan la distribuci?n base m?dulo 20 y la concordancia
  de edad adulta, presentaci?n, ropa, pelo corto, visibilidad abdominal, abdomen
  plano, abdominales, piercing y tatuaje. No hay 900 AnimationPlayers.
- Solo DLC3 activa 40 perfiles/64 muestras/120 MultiMesh. Los otros modos conservan
  20/32/60 y los archivos originales de assets/peatones. Se comprobaron los otros
  DLC y el men?; los cambios compartidos mantienen los valores previos por defecto.
- Alto Windows de DLC3: MSAA 2x, atlas solar 2048/rango 104, SSAO medio a media
  resoluci?n, LOD 8/28/82. Ultra: MSAA 4x, atlas 4096/rango 136, LOD 12/36/96,
  conservando SSIL/SSR/volum?trica. Se eliminan las seis vistas de sombra por
  luminaria puntual diurna; las sombras solares siguen activas. La configuraci?n
  global SSAO se restaura al salir de DLC3. Web conserva su perfil independiente.
- Material lejano omite microdetalle y movimiento secundario; mantiene skinning
  y apariencia. Los FX reservan buffers fuera de los pools activos y precalientan
  en el frustum real (el origen anterior pod?a estar oculto). Alto conserva 62
  gotas pero limita la niebla transl?cida a 8 part?culas por nube; Ultra conserva 10.

## Capturas y pruebas

- **150 capturas** Vulkan de los 40 perfiles en galer?a: rostro, perfil, manos,
  cabello, ropa, blink, tres LOD, cuatro fases de marcha y distancias 16/38 m.
  Se revisaron las caras de los diez grupos y muestras de las otras vistas.
  Ejemplos persistidos: `tests/evidence/dlc3_40/`; galer?a completa ignorada por
  Git en `.godot/dlc3-expansion/final40-review/`.
- `tests/run_headless_checks.py`: humanoid_conversion, dlc3_catalog, dlc3,
  graphics, dlc y menu_smoke: **OK**, sin errores GDScript. El runner falla
  tambi?n ante errores del motor aunque un test antiguo devuelva c?digo cero.
- Tests comprueban los 40 perfiles representados, 900 NPC, 120 lotes, LOD,
  UV2/huesos/materiales, blink, paleta/stride, atributos y apoyo de pies. DLC3
  comprueba adem?s las reacciones/ca?das/FX y los presupuestos Alto/Ultra.
- **Windows y Web compilados localmente** en `.godot/dlc3-expansion/windows/`
  y `web/`. EXE Windows arranca headless y termina por `--quit-after 60` (c?digo 0).
  La l?gica DLC3 se comprob? contra el PCK exportado con Godot console: **OK**.
- **Web runtime OK**: Chromium headless/SwiftShader llega men? ? DLC3 ? ciudad_lista,
  sin excepciones JS ni errores GDScript. Persiste la advertencia conocida del
  motor Web sobre occlusion culling deshabilitado, registrada expl?citamente.
- Todas las pruebas fueron sin sonido. GPU/capturas se ejecutan en un escritorio
  privado de Windows nunca activado, sin SwitchDesktop, inyecci?n de entrada ni
  cambios de foco en el escritorio del usuario. El servidor web es solo loopback.
- Se mantiene scripts/stamp_version.py para generar versi?n, fecha y autor del
  mismo commit en ambos paquetes. Los archivos ajenos de audio, im?genes y UIDs
  preexistentes se conservan fuera de los commits de esta tarea.

## Benchmark real final ? RX 6600 / 1080p nativo

Godot 4.7.2, Vulkan Forward+, 1920?1080, escala 1.0, VSync off, 900 NPC, seed 1020,
600 cuadros medidos/vista, 300 warmup/vista, modo live con f?sica a 60 Hz y cadencia
real STEP=0.115. FX calentados durante warmup. CSV y condiciones se guardan en
`tests/evidence/dlc3_40/`. VRAM medida: **742,52 MiB Alto / 948,45 MiB Ultra**.

| Perfil | Vista | FPS promedio | 1% low | P99 ms | GPU ms |
| --- | --- | ---: | ---: | ---: | ---: |
| Alto | inicio | 149.75 | 125.04 | 7.547 | 6.372 |
| Alto | cruce | 153.25 | 116.86 | 7.342 | 6.213 |
| Alto | lateral | 196.15 | 159.98 | 6.019 | 4.717 |
| Alto | disparo | 132.59 | 117.92 | 8.360 | 7.228 |
| Ultra | inicio | 101.71 | 77.61 | 12.279 | 9.408 |
| Ultra | cruce | 94.79 | 80.77 | 11.448 | 10.220 |
| Ultra | lateral | 97.37 | 90.61 | 10.941 | 9.960 |
| Ultra | disparo | 84.36 | 77.97 | 12.600 | 11.522 |

**Resultado:** Ultra supera el objetivo de 60 FPS incluso en 1% low en estas vistas.
Alto supera 120 FPS de promedio y mejora significativamente el punto de partida,
pero 1% low en cruce/disparo queda en **116,86 / 117,92 FPS**: el objetivo de 120
estrictamente estables sigue pendiente. No redondear esto como cumplimiento.

Se corrigi? el benchmark previo: ahora mide todo el intervalo entre cuadros,
no solo espera de render, y aplica la semilla antes de crear la multitud.
Sin `--live` conserva el stress determinista de un tick por cuadro. Los CSV
baseline/intermedios tienen 240 samples/90 warmup y ese modo; no son un A/B
estricto de los live finales. Los FPS hist?ricos superiores no son comparables.
Se descartan ejecuciones con errores de inicializaci?n; el benchmark ahora
aborta si falta la acci?n DLC3 o no hay 900 peatones.

## Pendientes concretos

1. Ganar el margen restante de 1% low en Alto, especialmente cruce y disparo,
   con sesiones m?s largas y registros por cuadro. No sacrificar cantidad de
   peatones/perfiles ni confundir P99 con la media del peor 1%.
2. Pulir tarjetas de pelo rizado y bordes de algunas prendas en primer?simo plano;
   hay ejemplos sin ocultar en hair_cards.png. No se generaron hebras nuevas ni
   cuarenta conjuntos de ropa distintos. El LOD lejano sigue perdiendo rasgos al
   ampliarlo; las capturas de distancia muestran el tama?o real de uso.
3. Ampliar comparaciones de ca?das/ropa en c?mara cercana y recorridos largos.
   Las reacciones funcionales est?n probadas; la galer?a corporal cubre marcha.
4. No se hizo comparaci?n contra ventana visible ni control del escritorio.
   Los benchmarks son v?lidos para las condiciones documentadas, no una garant?a
   de todas las c?maras/hardware o de cualquier carga externa del sistema.
5. No publicar ni hacer push a main: el workflow contin?a desplegando en ese caso.

Regeneraci?n y comandos: `shooter/people/README.md`.

---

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
