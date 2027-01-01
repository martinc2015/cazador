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
