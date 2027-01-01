# Cazador · segunda etapa audiovisual
## Alcance
Trabajar en main exclusivamente sobre sonido corporal y sangre. Conservar potencia, trayectoria, daño, controles, física de los diez segmentos, explosión, portada y menús. Objetivo de 120 FPS en RX 6600 a 1080p Alto. Windows y Web. Solo comprobaciones puntuales, privadas y mudas.

1. Reemplazar golpes huecos por masa amortiguada, humedad moderada, tela y arrastre. Leer contactos reales, velocidad relativa, masa, altura, parte y superficie (asfalto, cemento, tierra, pared, muebles, otros cuerpos). Agrupar impactos, variar muestras originales y limitar voces espaciales. Nada de golpes en vuelo.
2. Mantener abundancia con gotas grandes, medianas, microgotas y bruma breve. Gravedad, resistencia, estiramiento, colisión y proyección direccional. Carmesí y bordó sin emisión ni rosa. Humedad, espesor y secado bajo luz, sombra y flash. Manchas irregulares adaptadas a pendientes y paredes, escurrimientos, rastros al deslizar, charcos limitados al reposo y conservación al reactivar.
3. Reutilizar recursos y presupuestos por calidad y distancia. Verificar contactos, materiales, estabilidad, Windows y Web. Guardar avances y registrar errores, parámetros y siguiente paso tras cada bloque.

## Inicio
Git limpio en main, sincronizado con origin/main en e6b81b2. Sin cambios funcionales todavía. Próximo paso: localizar el disparador y las muestras de impacto en shooter/ragdoll.gd y arcade_action.gd. Las entradas siguientes actualizan el estado en orden cronológico.

## Diagnóstico
shooter/ragdoll.gd infería un golpe con un cambio de velocidad del torso de 3,6 m/s, incluso en vuelo. arcade_action.gd elegía landing.wav o masonry.wav según la dirección, con 12 voces rotativas en shooter/detonation.gd. No hay generador activo en el juego. La sangre usaba esferas, quads sin sombreado y un abanico de trióngulos fijo. Próximo paso: generar muestras originales y observar contactos de los diez cuerpos sin alterar el solver.

## Bloque 1 · documentación y audio fuente
AGENTS.md actualizado con reglas, mapa, comandos y publicación. tools/body_foley.py generó 21 WAV mono originales a 24 kHz, tres tomas de cada perfil fall_* en assets/audio. NumPy solo para regenerarlas. Importación Godot terminada. Ninguna escucha realizada. Git main base e6b81b2, cambios locales. Siguiente paso: reemplazar inferencia de velocidad por lectura de contactos, mezclar voces, luego sangre y verificaciones focalizadas.

## Bloque 2 · contactos reales
Base 03ab40b. shooter/body_contact.gd observa hasta dos contactos por segmento con PhysicsServer3D y selecciona el de mayor energía por cuerpo. Umbral 8 J y 1,45 m/s, pausa de 85–115 ms y arrastre cada 245 ms. shooter/ragdoll.gd transmite los eventos sin cambiar fuerzas ni articulaciones. shooter/detonation.gd precarga las 21 tomas y limita a 12 voces 3D y cuatro inicios por tick. arcade_action.gd reemplaza el disparador anterior. La tierra se identifica por metadato foley=soil, sin inventar suelos en la ciudad. tests/blast.gd registró 20 sonidos con Dummy a paso fijo, 52 cuerpos en vuelo, cero activos al concluir. Falta escucha subjetiva. Siguiente paso: implementar sangre de contacto, arrastre y reposo.

## Bloque 3 · materiales
Base bae255e. Nuevos shaders shooter/blood.gdshader (ruido, microgotas, película húmeda, secado y escurrimiento) y shooter/drops.gdshader (gota asimétrica). Pendientes de conexión y compilación en GPU. Próximo paso: integrar en arcade_action.gd con un conjunto limitado de contactos y gotas balísticas.

## Bloque 4 · integración visual
shooter/blood.gd administra gotas con barrido de segmento, gravedad y resistencia, huellas orientadas, arrastre y charcos de reposo. shooter/blast.gd conecta el reposo y arcade_action.gd integra materiales y ciclo de actualización. Límites de 48/88/144/216 huellas, 20/38/72/112 gotas físicas además de los emisores existentes. Crecimiento 5,4 s, secado 56 s, persistencia máxima 145 s o reciclado por presupuesto. Próximo paso: comprobar compilación y contactos con tests/blast.gd y tests/dlc3.gd, revisar captura y Web.

## Verificación intermedia
Corregido error de inferencia de count en blood.gd. Pruebas de DLC3 y blast con Godot 4.7.2 Dummy. El límite artificial --quit-after 800 cortó el drenaje del audio a FPS fijos, sin ese límite no hubo errores en la repetición. 54 charcos de reposo contabilizados y 52 cuerpos en vuelo. Captura privada en RX 6600 sin errores de shaders. Próximo paso: revisar de cerca iluminación y secado, perfil sin capturas y exportación Web.

## Ajustes tras captura
La primera medición de seis disparos en Alto fue 113,17 FPS de media. La pintura vial elevada recortaba las manchas. Se ajustaron profundidad proyectada y albedo local, sin cambiar exposición global. Se evitan consultas de segmentos lentos que no participan en soporte y se priorizan charcos frente a microgotas. Pendiente verificar el resultado final y validar la exportación.

## Bloque 5 · revisión gráfica
Capturas privadas de pavimento mojado, destello y secado en .godot/wet.png, lit.png y dry.png. El rojo se oscurece y las líneas ya no cortan las manchas. La zona más iluminada sigue aclarándose. AGENTS.md recoge el nuevo sistema. Siguiente paso: guardar bloque gráfico, registrar la medición y completar verificaciones antes de cerrar.

## Cierre de la segunda etapa
Último commit funcional 47045af en main, precedido por bae255e (audio) y 03ab40b (guía y fuentes). Este cierre se guarda en un commit de documentación posterior. Consultá `git log -1 --oneline` y `git status -sb` para identificarlo. Remoto al iniciar e6b81b2. Cambios locales, sin push ni publicación. Se descartaron solo metadatos ajenos regenerados por el importador durante esta sesión.

- Windows, Godot 4.7.2 con audio Dummy. tests/blast.gd pasó con 52 cuerpos en vuelo, 54 charcos y cero cuerpos activos al finalizar la espera. tests/dlc3.gd pasó a velocidad normal. A velocidad artificial fija la salida rápida de DLC3 puede dejar recursos del audio pendientes. No usar --quit-after para acortar el drenaje.
- Exportación local Web y tests/web_dlc3_smoke.py en Chromium con SwiftShader correctos. Aviso conocido de oclusión deshabilitada en Web. Sin pruebas de rendimiento Web. No se modificaron menús, controles, curvas de daño, articulaciones, impulsos ni trayectoria.
- RX 6600, Forward+, 1080p Alto, 900 peatones, escritorio privado, 10 s sin capturas, seis disparos. Última corrida en .godot/av-gpu.log con 110,30 FPS de media, p95 de 14,58 ms, máximo de 43,58 ms, memoria estática final 126,29 MiB. Objetivo de 120 FPS pendiente. Las imágenes y logs bajo .godot son locales e ignorados por Git.
- Corregida la pérdida de acentos de las primeras entradas de este archivo por la codificación de PowerShell.

### Pendientes en orden de prioridad
1. Próximo paso exacto: perfilar por separado body_contact.read y blood.tick en el caso de seis disparos de tests/blast.gd mediante tests/run_isolated_render.py. Comparar con la medición anterior antes de cambiar presupuestos. Evaluar agrupar las huellas pequeñas en MultiMesh. Mantener abundancia, lógica y calidad.
2. Con autorización para escuchar, comparar las tres tomas de cada perfil y la mezcla durante caídas múltiples. Las mediciones con Dummy verifican eventos, no la percepción de peso. No hay terreno de tierra etiquetado en el distrito actual. Prop y pared usan heurística por capa, altura y normal salvo metadato explícito.
3. Revisar esquinas finas y pendientes en cámara cercana. Las gotas físicas trazan segmentos y las huellas grandes prueban cuatro extremos. La niebla y las microgotas de relleno son visuales. El secado y el destello se verificaron en capturas de pavimento, sin cubrir cada material ni toda condición de luz.
4. Al terminar cada tarea con cambios verificados, seguir la regla de push automático de AGENTS.md. No regenerar WAV, repetir la auditoría ni rehacer trabajo terminado.

## Entrega posterior al cierre local e7ba0af
El usuario pidió subir siempre los cambios al terminar. Esta entrega incluye los cuatro commits locales y la actualización de esa regla. Para consultar el resultado, buscar en GitHub Actions el flujo de publicación del SHA de entrega y contrastar la versión con Pages.

## Prioridad actual sobre los pendientes anteriores - audio de bazooka
Base 8d9e4d2. Aislar disparo, vuelo, cola de explosión y contactos. Comparar con y sin personajes, quitar el origen de los golpes artificiales y verificar los recursos exportados en Web. No tocar física, controles ni imagen.

### Aislamiento inicial
Se reconstruyó la síntesis original de ignition, jet y blast desde el historial de trabajo con semilla 823 y se comparó el PCM. Cero muestras diferentes en las tres pistas. El disparo tiene cuatro pulsos de ruido y sinusoide amortiguada de 102 a 190 ms. La explosión tiene 60 de 270 a 2680 ms. Ambos los repiten con cinco retardos. Jet es continuo. Los escombros y el frente de presión visuales no disparan audio independiente. La biblioteca de contactos se activa por separado. Comparación instrumental sin altavoces. Siguiente paso: disparos controlados sin personas y con ocho.

### Comparación anterior al cambio
tests/launcher_audio.gd disparó dos veces al mismo pavimento, cuadro 15 en ambos casos. Sin personajes se reprodujeron ignition, jet y blast con cero voces de contacto. Con ocho se usaron los mismos archivos y la primera voz corporal llegó al cuadro 96. Los pulsos estaban impresos en la mezcla aun en la calle vacía. Se reemplazaron los generadores de presión y disparo sin pulsos ni repeticiones circulares, y el foley por ruido de banda grave sin ataques en serie. El jet continuo queda intacto. Siguiente paso: importar, comparar ambas escenas y verificar bytes del PCK Web.

### Corrección y comprobación final de audio
- arcade_action.gd reproduce launcher_exhaust.wav en _launch_pulse y launcher_pressure.wav en _launch_flash. tools/launcher_audio.py conserva la base de presión y gases con reverberación difusa causal. Se eliminaron los 64 ataques de seno y ruido con caída exp(-91t) y sus copias. scripts/action_sfx.py conserva solo la generación de la ametralladora.
- tools/body_foley.py genera 21 contact_*.wav con compresión grave, tejido y roce sin oscilador ni sucesión de clics. shooter/detonation.gd usa las nuevas tomas y una variación de tono menos aguda para extremidades. shooter/body_contact.gd informa si el otro cuerpo está en movimiento para que _body_hit omita solo el audio de ese par. No se tocaron impulsos, efectos gráficos ni jugabilidad.
- Godot 4.7.2 con Dummy a 60 Hz, tests/launcher_audio.gd. Tras el cambio los dos tiros impactaron en el mismo punto y cuadro que antes. Cero voces de contacto sin personajes y 12 eventos de audio con ocho, el primero en el cuadro 96. Comparación PCM instrumental en ventanas Hann de 10 ms y banda 900–8900 Hz. En los primeros tres segundos, desde los 80 ms, 19 ventanas superaban en 8 dB la mediana móvil de 150 ms en blast y ninguna en launcher_pressure. Pico de ambos WAV de −2,1 dBFS.
- Exportación Web local y prueba Chromium/SwiftShader correctas con advertencia conocida de oclusión. node tests/web_launcher_audio.mjs .godot/cazweb/index.pck comprobó mapa y bytes de los 24 recursos incluidos tras splitDistrict, sin rutas retiradas. No se consultó el despliegue remoto.
- Se entrega en main con el commit que contiene este registro. Próximo paso prioritario: validar de oído disparo, cola de explosión y caídas sobre pavimento. El análisis fue silencioso, sin escucha subjetiva. No dar por confirmada la percepción del timbre hasta entonces.

## Prioridad nueva — destrucción corporal dinámica para bazooka

Base 5d0a6d1. Primero cerrar lo verificable del audio de la bazooka y conservar la corrección del ruido de madera. Mantener todas las mejoras anteriores. Esta etapa se aplica solo a la bazooka.

1. Implementar desmembramiento dinámico de brazos, piernas y otras partes, parcial o completo según intensidad y con variaciones por personaje. Estética de acción arcade realista original, conservando silueta, proporciones, ropa y aspecto individual.
2. Integrar los diez cuerpos físicos existentes con separación visual en MultiMesh y animación por textura. Crear mallas independientes cuando haga falta. Evitar duplicación, estiramiento y deformaciones. Conservar pose y velocidad al separar.
3. Velocidad, giro, masa, gravedad, colisiones, rebote y fricción por segmento. Contacto con suelo, paredes y mobiliario. Reaccionar a explosiones posteriores por posición real. Reposo estable sin flotación. Integrar sangre y conteo único de bajas.
4. Sonidos amortiguados solo en contactos, nunca en vuelo. Conservar límites de voces y evitar el retorno de golpes de madera.
5. Reutilizar segmentos, aplicar reposo, LOD por distancia y presupuesto dinámico de objetos para Windows y Web. Objetivo de 120 FPS en RX 6600 a 1080p Alto. No sacrificar calidad previa.
6. No tocar controles, portada o menú ni perjudicar la ametralladora. Usar exclusivamente recursos propios o compatibles. No copiar recursos de otros juegos.
7. Solo pruebas focalizadas. Registrar cada bloque, archivos, tareas pendientes y próximo paso. Si falta contexto, priorizar guardar trabajo. Al completar, documentar arquitectura y directivas permanentes en AGENTS.md sin mencionar otros videojuegos. Commit y push normal a main.

Estado inicial: sin cambios de implementación. Próximo paso: validar audio actual y revisar topología, articulaciones y paleta de poses.

### Audio y arquitectura inicial
Godot 4.7.2, tests/launcher_audio.gd con Dummy a 60 Hz. Misma secuencia que en 5d0a6d1: cero voces en vacío, primera en cuadro 96 con ocho personajes. La corrección de las muestras está implementada y verificada instrumentalmente. Escucha humana pendiente por ejecución silenciosa. No se regeneraron las pistas.
Los modelos tienen una superficie indexada por LOD. UV2 contiene perfil, material, dos huesos y peso. Se prepararán parches de costura offline para los 40 perfiles y tres LOD sin editar mallas originales. Se reutilizarán diez cuerpos con nueve uniones y una máscara por actor en la textura de poses. Siguiente paso: generar y validar índices y cierres independientes.

### Bloque visual
tools/build_segment_seams.gd produjo 120 parches en shooter/segment_seams.res (3,24 MB). Se conservan mallas originales. shooter/segment_meshes.gd prepara una malla indexada compartida por perfil y LOD solo si hay cortes. Se duplican bordes y se cierran caras cuando dos grupos dejan de estar conectados. people.gdshader lee máscara en texel 30, crowd.gd excluye al actor del lote original y usa límites extendidos. shooter/blast.gd amplía la paleta una columna. Falta activar roturas, manejo de reposo y reimpacto por grupo y verificar GPU y Web.

### Bloque físico
shooter/ragdoll.gd libera las uniones elegidas sin crear cuerpos, mantiene los hijos aún articulados y calcula reposo por grupo. shooter/blast.gd y arcade_launcher.gd distinguen un impacto directo contra una pieza del torso y aplican un impulso por grupo expuesto. shooter/body_contact.gd omite segmentos inmóviles y mantiene el límite de voces. No se alteraron radios, daño ni puntuación. Próximo paso: comprobar geometría y simular separación, segundo impacto y reposo.

### Incidencias en verificación
La primera captura reveló triángulos estirados y el ensayo de reposo mostró grupos pequeños rodando más de siete segundos. tests/segment_meshes.gd detectó que el generador reutilizaba por referencia dos arrays de índices. Se crean arrays distintos por malla. Se ajusta la amortiguación de las piezas libres y su umbral de reposo. Próximo paso: regenerar, exigir cero triángulos con propietarios mezclados y repetir captura antes de guardar el bloque.

### Validación de índices corregidos
Nueva generación de segment_seams.res (3.387.415 bytes). tests/segment_meshes.gd verificó las 120 mallas con cero triángulos entre propietarios distintos. Capturas privadas en Forward+ con 32 personajes sin los estiramientos de la primera ejecución. El escenario con 54 bajas llegó a cero cuerpos activos tras 420 ticks. Siguiente paso: verificar por separado reimpacto de pieza a más de 16 m del torso, probar Web y medir sin capturas.

### Prueba de grupos
tests/blast.gd cubre las nueve articulaciones, 33 máscaras entre 54 bajas, pieza a más de 16 m del torso, impacto directo sobre la pieza sin despertar el torso ni repetir KO. El primer benchmark sin capturas dio 104,59 FPS. Se añadió presupuesto de colisión entre extremidades por plataforma, prioridad hasta 9 m y salida de CCD para piezas lentas próximas al piso. Se conserva el número de segmentos y las colisiones con el mundo. Siguiente paso: verificar los ajustes en Windows y Web.

### Cierre de la implementación en main

- Godot 4.7.2 en Windows. tests/blast.gd registró 54 bajas, 33 patrones de separación, 52 cuerpos en el aire y cero activos a los 420 ticks. La pieza aislada recibió un nuevo impulso sin duplicar la baja. tests/dlc3.gd pasó el control de armas. tests/launcher_audio.gd registró cero sonidos corporales en la calle vacía y 12 con ocho personajes, el primero en el tick 86. La ejecución fue silenciosa. Queda pendiente la escucha subjetiva.
- Exportación Web local con segment_seams.res incluido. tests/web_launcher_audio.mjs validó 24 recursos de audio sin referencias retiradas. tests/web_dlc3_smoke.py completó el arranque en Chromium con SwiftShader y dos advertencias conocidas del motor. El arranque no mide rendimiento de juego en navegador.
- Windows, Vulkan Forward+, RX 6600, 1920 × 1080 Alto, 900 peatones, seis disparos y 110 bajas en unos diez segundos sin capturas. Promedio 104,54 FPS, p95 de cuadro 14,347 ms, máximo 46,978 ms, memoria estática final 135,35 MB y VRAM 756,96 MB. El objetivo de 120 FPS sigue pendiente.
- AGENTS.md documenta el generador, la máscara, los lotes, los grupos físicos y las pruebas. Git de partida en main al día con origin/main en 5d0a6d1. El commit que incorpora este cierre se identifica con `git log -1 --oneline -- shooter/segment_seams.res`. El push normal a origin/main es el último paso de la sesión. No se comprueba Pages salvo pedido expreso.
- Próximo paso si se retoma rendimiento: medir por separado la creación inicial de lotes en SegmentMeshes.assemble y el costo de física en los picos, con la misma escena de seis disparos. Conservar la calidad y las reglas de daño.

## Inicio, adaptación y ventanas · base df527d2 en main
1. Medir antes y después menú, Jugar, etapas, memoria, primera ejecución y repetición en Windows y tamaño y arranque Web. Optimizar recursos, caché e inicialización sin trasladar pausas al primer disparo ni cambiar portada.
2. Automático persistente y reversible, detectar capacidades disponibles y cambios de hardware sin inventar datos. Medir cuadros, aplicar histéresis, escalado configurable, presupuestos visuales y mantener cuatro perfiles manuales, preferencias, 900 personajes y lógica.
3. Ventanas con grietas y aperturas progresivas, cobertura y rotura por onda, interiores, marcos y estado persistente. Fragmentos irregulares físicos reutilizables, partículas y sonido 3D original limitado. Conservar controles, armas, daño, ragdoll, sangre y audio previo.
4. Verificaciones puntuales privadas, registrar mediciones y pendientes, documentar AGENTS y terminar con commit y push normal. Siguiente paso inmediato: medir la base sin cambios funcionales.

### Medición base
tests/startup.gd en escritorio privado RX 6600, Forward+, 1080p Alto sin VSync y Dummy. Dos procesos sucesivos, sin vaciar cachés del sistema. Motor 671/1105 ms, primer menú dibujado 773/1180 ms, Jugar inmediato hasta primer cuadro controlable 1792/1751 ms. Marcas temporales retiradas de city y crowd. Entrada a escena 275/251 ms, construcción ciudad 271/271, material y animaciones 551/559, MultiMesh 153/159, rutas y población 43/43, calidad 188/182, HUD y acción hasta escena lista 142/138 y primer render 168/148. Pico estático Godot 263 MiB. Web anterior 49.676.072 B de menú y 23.176.156 B diferidos. Siguiente paso: solapar texturas y modelos con la escena, eliminar recursos redundantes y separar el distrito Web.

### Arranque optimizado
start_menu y direct_start solicitan escena, atlas y mallas en segundo plano durante el menú nativo con menos concurrencia hasta 4 GiB. crowd usa directamente la animación activa. export_presets, scripts/split_pck y web/shell difieren materiales, modelos y audio de partida, omiten en Web modelos antiguos redundantes y mapas sin uso, adelantan descarga. Primeros resultados antes de vidrios 1098/1050 ms de Jugar a control, pico mayor de 354/358 MiB por decodificación paralela. Cierre apresurado de tests/startup dejaba objetos de audio, se añadió drenaje explícito. Siguiente paso: perfil automático y luego comprobar el paquete dividido real.

### Adaptación gráfica
graphics.gd conserva los cuatro perfiles y el Auto preexistente. Detecta datos disponibles del adaptador, renderizador, pantalla, hilos y RAM. Reevalúa cada inicio y guarda solo una firma local de cambio. No estima VRAM libre ni núcleos físicos. graphics_options ofrece escala 3D por perfil o 70/85/100 %. desktop_quality y city adaptan Auto según objetivo limitado por FPS/VSync con ventanas de tres segundos, dos para bajar, cinco para recuperar y 55 s de protección tras descenso. tests/graphics pasó los cuatro niveles, se amplió con restauración de escala y recuperación. Web base empaquetada en Chromium local con SwiftShader, portada 1055 ms y ciudad 3893 ms. Próximo paso: asociar el MultiMesh de fachadas a trazas y daño persistente.

### Vidrios e integración
shooter/windows.gd registra planos por celda en district, calcula trazas UV y daño persistente en atlas. glazing.gdshader conserva marcos e interior por paralaje. city reemplaza el volumen que tapaba pisos superiores por los tres retranqueos reales y retira cajas de vidrio. arcade_action, arcade_launcher y shooter/blast integran trazas y onda con oclusión. shooter/glass_fx genera tres juegos Voronoi compartidos, cascos convexos, partículas y voces de contacto. tools/glass_audio.py generó siete WAV originales. Próximo paso: verificar geometría, oclusión, reposo, mezcla y paquete Web.

### Integración y ajustes
tests/windows.gd encontró 13.607 ventanas. Prueba privada RX 6600 con 16 ventanas afectadas, hasta 76 fragmentos, 57 primeros contactos y cero activos a los cuatro segundos. Una captura reveló balcones sin cobertura y se añadieron obstáculos estáticos agrupados en capa 32 para impedir rotura a través de parapetos y toldos. Capa 16 para restos sobre bancos. Se corrigieron un valor predeterminado de configuración ausente y vibración de cristales en contacto. La carga de la escena completa en un hilo dejaba referencias sin liberar, por lo que solo se paralelizan recursos de datos. Se limita concurrencia hasta 8 GiB. Primer paquete Web dividido 1.324.348 B + 43.607.052 B, smoke local correcto. Optimización adicional con tools/bake_grove.gd y grove_mesh.res (15,75 ms de generación evitados) y cortes de carga Web por tiempo en lugar de cada ocho mallas. Próximo paso: validar las versiones finales y medir.

### Pruebas de carga y ventanas
Se corrigió una descarga prematura de tickets de ResourceLoader cuando el menú salía del árbol. tests/startup con cachés locales dio 1092 y 1068 ms de Jugar a control. tests/windows usa ahora _fly del lanzador, con colapso, oclusión, 62 contactos y reposo a 4 s, conserva daño y reutiliza piezas. Se prepararon dos copias instrumentadas bajo .godot, sin otras ramas, con ejecutables Windows release de df527d2 y de esta tarea. Un primer arnés quedó bloqueado y se reemplazó por marcas explícitas de tiempo. La primera ejecución nueva tuvo una pausa de 1077 ms entre fin de escena y primer cuadro y las dos posteriores 144 ms. Se mueve la precarga al primer cuadro presentado para no retrasar el dibujo de la portada. Siguiente paso: comprobar transición final, Web y regresiones focalizadas.

### Cierre de inicio, Auto y vidrios
- Ejecutables Windows instrumentados en escritorio privado con audio Dummy, RX 6600 y Ryzen 7 5800X a 1920 × 1080, sin VSync. Con caché local, tres corridas por versión, marcas en ms desde el motor. Base df527d2 menú 652/1032/656 y control 2104/2504/2102, transición 1452/1472/1446. Nueva precarga después del primer dibujo, menú 718/676/671 y control 1579/1827/1555, transición 861/1151/884. Media de transición 1,457 a 0,965 s, ahorro de 0,491 s (33,7 %). Se midió antes de sumar las tomas alternativas de audio de vidrio y la dirección final de los fragmentos. No se vaciaron cachés de drivers. En el primer arranque observado antes de desplazar la precarga, el nuevo ejecutable tardó 2,606 s totales y 1,773 desde Jugar, con 1,077 en el primer render. No prometer ese ahorro en frío.
- Medición final independiente de tests/startup.gd con Godot 4.7.2. Menú 762 ms, control 1849 ms, transición 1087 ms, memoria estática 137 MiB al entrar y 410 MiB de pico frente a 263 iniciales. Concurrencia limitada en equipos con hasta 8 GiB. Perfil detectado Alto. Sin datos fiables de VRAM libre ni núcleos físicos. En el ensayo de seis disparos de tests/blast a 1080p Alto con 900 peatones, 107,55 FPS, p95 14,06 ms, máximo 53,785 ms, 756,38 MiB de VRAM asignada. No se alcanzaron 120 FPS.
- Web final preparada localmente como en Pages. PCK de arranque 1.328.420 B y distrito 43.991.232 B, suma 45.319.652 B frente a 72.852.228 B del PCK dividido anterior. Motor Brotli de 7.095.787 B aparte. Chromium headless con SwiftShader en localhost, portada de 1055 a 1031 ms y ciudad de 3893 a 3552 ms. Sin extrapolar a Internet ni a hardware móvil. Smoke y verificación de los 24 recursos de audio anteriores correctos. Permanece el aviso de oclusión deshabilitada en esa plantilla.
- tests/graphics y direct_start pasaron niveles, escala, persistencia, recuperación, menú y reinicio. tests/blast mantuvo 54 bajas sin duplicados, 33 máscaras y cero cuerpos activos al final. tests/windows pasó en Dummy y GPU, disparos reales de ametralladora, traza de misil, explosión con y sin impacto directo, coberturas, 16 ventanas afectadas, 76 cuerpos, 68 primeros contactos en GPU, cero activos tras cuatro segundos y reciclaje conservando roturas. Capturas locales .godot/pane-*.png. Dos variantes de cada uno de los siete sonidos, sin escucha subjetiva.
- AGENTS actualizado. Se entrega en main con el commit que contiene este cierre y push normal a origin/main. Identificar SHA con git log -1 --oneline -- shooter/windows.gd. No se consulta Pages. Próximo paso sugerido para rendimiento: aislar el costo de las primeras compilaciones en un perfil de usuario nuevo y medir el pico de memoria con 8 GiB reales. Quedan sin probar otros equipos físicos, escucha y velocidad real de descarga en redes externas.

### Auto gráfico por hardware · base 933e5d4
- El perfil inicial usa GPU activa, hilos disponibles, RAM informada y tamaño de ventana. Windows y Web mantienen sus propios perfiles. La web consulta su propio canvas una vez si el nombre del adaptador no identifica el modelo; sin extensión, usa la información disponible. Un nombre genérico o mucha RAM no habilitan Alto por sí solos. El renderizador por software no sube de Bajo (Muy bajo en móvil).
- La adaptación mide cuadros de la sesión, limita ascensos, añade espera tras un descenso en móvil y no modifica el perfil manual ni la escala guardada. No se modificaron texturas, ciudad, cantidad de peatones, controles ni mecánicas.
- Validación: Godot 4.7.2 oficial, importación y suite gráfica con cuatro niveles correctos, 54/54 comprobaciones focalizadas (GPU representativas, límites, trazas sintéticas y persistencia). Chromium headless/WebGL2 con SwiftShader: adaptador del propio canvas legible, contexto conservado y fallback sin extensión. No es un benchmark ni una medición con GPU física; resta contrastar en hardware Windows y teléfonos reales.

### Carga y limpieza conservadora · base d0dea38
- Portada: se conserva el WebP original (modo Keep File de Godot) y se crea la textura al abrir el menú. Sin recomprimir ni reducir resolución; ambas decodificaciones RGBA de 1279×720 dieron exactamente el mismo SHA-256 f3bd9e8ce7c9f7ecb4e9975f70f84d256c7f3d010c7458fdeb307c48afe80cd6. La textura pertenece al menú y ya no a una precarga constante. Se excluye tools/* (generadores offline) de las exportaciones sin borrar fuentes.
- Medición de paquetes con el mismo Godot 4.7.2 y checkout: textura de portada 1.093.544 → 173.994 B. PCK Web de arranque, 1.425.340 → 491.556 B (−933.784 B; −65,5%). Distrito 43.991.232 B, idéntico byte a byte; no se tocó ninguna mecánica ni recurso de partida. No hubo entradas duplicadas en el PCK previo; gzip del distrito apenas ahorraba 0,45%, por lo que no se añadió otra capa de compresión.
- Validación: importación Godot 4.7.2 sin errores; prueba de título, botones, configuración y pixels en fuente, PCK Web inicial aislado y PCK Windows aislado (ejecutados en Linux headless, no navegador/Windows físico). Se añade prueba a CI y comprobación de los bytes de portada al preparar Web. No se midió FPS, red real, ni tiempo de arranque con GPU: el porcentaje reportado corresponde exclusivamente a los bytes del PCK inicial.
