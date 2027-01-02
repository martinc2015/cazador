# Cazador · Física de explosiones

## Pedido original completo

Trabajá sobre Cazador 1.098, rama main, utilizando Astra High.

OBJETIVO

Revisá exhaustivamente cómo salen despedidos los personajes por las explosiones de la bazooka y mejorá sus físicas ragdoll para conseguir el mayor realismo posible, conservando la espectacularidad y jugabilidad actuales.

Revisá especialmente:

- Transición natural desde la animación de marcha al ragdoll.
- Trayectorias, gravedad, aceleración e inercia.
- Distribución del peso corporal y centro de masa.
- Rotación natural del cuerpo durante el vuelo.
- Movimiento independiente y articulado de brazos, piernas, cabeza y torso.
- Límites anatómicos de las articulaciones.
- Colisiones contra edificios, vehículos, suelo y demás obstáculos.
- Rebotes, fricción, deslizamiento y posición final.
- Eliminación de movimientos robóticos, flotaciones, giros exagerados, vibraciones y posturas imposibles.
- Continuidad física cuando un personaje recibe nuevos impulsos.

Analizá visualmente las simulaciones a velocidad normal y cámara lenta, cuadro por cuadro cuando sea necesario. Compará diferentes situaciones y corregí los defectos que encuentres.

Revisá especialmente shooter/ragdoll.gd, shooter/blast.gd, crowd.gd y los demás componentes relacionados.

Conservá las mecánicas actuales, efectos visuales, sonidos, controles, 900 peatones, calidad gráfica y rendimiento. No reduzcas la potencia actual de la bazooka.

Realizá pruebas focalizadas, evitando auditorías innecesarias.

GESTIÓN DE CUOTA Y CONTINUIDAD — PRIORITARIO

Queda aproximadamente un 34 % de la cuota de cinco horas.

Desde el comienzo creá un archivo PROGRESO_FISICAS.md en la raíz del proyecto y actualizalo después de cada bloque de trabajo, sin esperar al final.

Registrá en ese archivo:

- Objetivo original completo.
- Estado inicial y problemas detectados.
- Archivos y funciones revisados.
- Cambios implementados y su justificación.
- Parámetros anteriores y nuevos.
- Pruebas realizadas y resultados reales.
- Intentos descartados y motivos.
- Errores pendientes.
- Porcentaje estimado de avance.
- Próximos pasos exactos para continuar.
- Estado de Git y último commit.

Si queda poca cuota o contexto, priorizá guardar inmediatamente todos los avances y dejar el proyecto en un estado consistente.

No dependas de la memoria de esta conversación. El MD debe permitir que una sesión completamente nueva continúe exactamente donde quedaste, sin repetir investigaciones ni perder avances.

Si ya existe PROGRESO_FISICAS.md, leelo y retomá desde el último punto pendiente.

No publiques cambios incompletos ni sin verificar. Cuando finalices completamente, seguí las instrucciones de AGENTS.md para commit, push y publicación.

Trabajá autónomamente hasta completar el objetivo o agotar la cuota disponible. Mostrá una barra de progreso periódicamente.

## Inicio · 3 %

No había registro previo. main limpia, origin/main y build_info.json en 301f955615ebb0166ec25df1d096250a4ea21326, 1.098. Leídos AGENTS.md, PENDIENTES_MEJORAS.md y la guía visual. Sin selector de Astra High ni medidor de cuota disponible en esta sesión. Sin cambios de juego ni pruebas aún. Siguiente bloque, seguir el impulso desde blast hasta las velocidades de los cuerpos y medir la referencia antes de editar.

## Diagnóstico · 20 % · main 301f955 sin commit nuevo

- Recorrido shooter/blast.gd (detonate, push_detached, update), crowd.gd (_advance, receive_hit, _step_fall, fall_pose_current), pedestrian_sight.gd (_pose), shooter/landing.gd (update), shooter/ragdoll.gd (build, _hinge, _center_cone, impulse, kick, sync, rest_groups), body_contact.gd, city.gd y district.gd. La marcha se congela en la fase correcta pero sin velocidad articular. detonate borra fall_sim antes de transferir vel y w. impulse gira alrededor del origen del segmento raíz, con giro XYZ aleatorio ×0,47 y escalas aleatorias distintas por hueso. Desvía la trayectoria y da poca respuesta diferencial. Las máscaras 15/11 omiten bancos, cestos (16) y balcones (32). El distrito tiene viaducto, sin vehículo dinámico identificado. Probar volumen equivalente.
- Godot Windows 4.7.2 en $env:TEMP/tortugas-godot, Dummy, escritorio privado tests/run_isolated_render.py. tests/blast.gd, RX 6600 Alto 1080p, seis explosiones, sin capturas, 96,76 FPS p95 15,947 ms, 110 bajas, 37 activos al corte. En .godot/flight1098/run.gd, tres peatones a 60 Hz con v=(0,5.4,-7.24), error inicial de velocidad del centro ponderado hasta 0,57 m/s. Primera cámara A deja un sujeto parcialmente fuera. En cuadros 40 y 70 la persona central gira de costado hasta casi invertida. Repetir con yaw 0, FOV 55, PNG en base y B, 960×540 Forward+ Alto, semilla 4271, rutas 1020. Originales .godot/flight1098/{ragdoll,blast}.gd.
- Próximo paso, hacer reproducibles las comprobaciones de impulso y obstáculos, conservar velocidad corporal y marcha al activar, repartir rotación según punto de presión y masa, verificar límites, vuelo y reposo. No tocar curvas, potencia, umbrales, audio ni render.

## Primer cambio · 40 % · main 301f955, cambios locales

- shooter/blast.gd transfiere velocidad de paso escalada por el avance, salvo reacción congelada, y rescata vel/w de fall_sim antes de borrar. shooter/ragdoll.gd build, _inherit_stride (muestra anterior a 60 Hz, giro de ruta hasta 3 rad/s y límite 12 rad/s), inherit_fall, impulse, kick y set_detail. Centro de masa de la cápsula antes automático, ahora fracciones 0,50 torso/cabeza, 0,44 brazos y muslos, 0,43 antebrazos y 0,55 piernas con calzado. Masas originales intactas. Respuesta regional 0,94–1,18 normalizada por masa, giro calculado con brazo de presión e inercia del grupo. Amortiguación angular 1,85/2,5 a 1,05/1,65 y lineal 0,18 a 0,06. Máscaras 15/11 a 63/59. Sin cambios al material de fricción 0,72 y rebote 0,018, gravedad, topes de 23 m/s y 19 rad/s, curvas ni cortes.
- Godot 4.7.2 headless Dummy a 60 Hz, tests/ragdoll.gd pasó 40 perfiles, error de anclaje 0,0053 mm, apoyo −10,6 a −3,2 mm. tests/blast.gd pasó, 54 bajas, 33 máscaras, 53 en vuelo, 24 sonidos, 41 charcos y 4 activos en el paso 420. B en .godot/flight1098, error por componente de velocidad inicial ≤0,000001 m/s, pero tres giros cerca de −4,7 rad/s en X. Revisar posible saturación, actividad residual, secuencias y rendimiento.

## Afinación y pruebas · 60 % · main 301f955 local

- Descartada B. Los tres sujetos daban casi la misma vuelta de cabeza (cuadros 30 y 70). monitor.gd confirmó que los cuatro activos a 7 s eran torsos sueltos rodando a 0,22–0,46 m/s, detenidos a 12 s. En C, brazo del torso ×0,24 en vez de ×0,55, se proyecta el origen de la onda sobre el eje del segmento y se suaviza el límite a 4,2 rad/s (9 sueltos) en vez del corte brusco 5,2. Amortiguación de giro del torso separado 3,25 al apoyar por debajo de 3 m/s, se restituye 1,05 al relanzarlo. C muestra giros en sentidos diferentes, con apoyo de frente, sobre hombro y de espalda. Misma velocidad media inicial objetivo.
- tests/ragdoll.gd incluye traspaso de caída, marcha cruzando fase cero, velocidad ponderada, aceleración y segundo impulso en vuelo, más contactos y reposo con pared, caja estática de 1,9 × 4 × 1,6 m, obstáculo de 52 cm y barrera fina en capas 1, 2, 16, 32. El primer test esperaba normal Z > 0,5 y falló en la capa 16. El paso 20 mostró contacto oblicuo (0, 0.908, 0.419) y en 22 superior. Se verifica la identidad real del objeto. No se encontró tráfico en movimiento.
- Headless a 60 Hz pasó con los cuatro contactos, 40 perfiles, anclaje máximo 0,0047 mm, apoyo −11,8 a −4 mm. blast 54 bajas, 53 en vuelo, 33 máscaras, 0 activos a 7 s, 24 sonidos, 43 charcos. Investigar caída del conteo de charcos respecto de la referencia histórica sin forzar efectos. Siguiente, reproducir secuencias base/C a 1× y 0,25×, medir rendimiento y validar Windows y Web.

## Apoyos elevados · 70 % · main 301f955 local

- Referencia aislada creada en .godot/flight1098/reference con git archive de HEAD e importación. Base headless real 54 bajas, 35 máscaras, 53 en vuelo, 0 activos, 24 sonidos y 54 charcos. El monitor pools.gd falló al comparar Array con bool y se corrigió solo en .godot. Se descartó un aviso de recursos al forzar salida a 700 pasos, con salida normal termina limpio.
- Las 11 superficies omitidas en C corresponden a y=2,525 y 4,4225, toldos y balcones. En shooter/blood.gd stamp los tres rayos de comprobación de charco usan ahora máscara 59 en vez de 11, conservando 11 en el resto. Pasan blast y la observación de apoyo, 53 charcos. Un punto en (-8.946, 2.525, 28.280) no superó el rayo, sin forzar marcas en vacío.
- Comparación local .godot/flight1098/comparar.html. Siguiente, terminar evaluación en Chromium a dos velocidades, verificar rodadura solo con contacto del grupo, rendimiento y pruebas de plataforma.

## Revisión visual y rendimiento · 82 % · main 301f955 local

- .godot/flight1098/play.py reprodujo comparar.html en Chromium sin ventana ni audio hasta el cuadro 180 a 1× y 0,25×. Inspección de muestras de la reproducción y PNG originales de ambas secuencias, no de cada píxel. En el paso 19 ya se distingue la zancada, en 54 queda un giro invertido en el centro, en 76 y 82 se ven los apoyos frontales y laterales y la rotación sobre el hombro. El giro central se resuelve hacia el paso 86. No hubo marcha en bucle al despegar ni cambios de geometría. Cámara de prueba en X=0, Y=2,7 y Z=8,2−6,15t con t hasta 1,12 s, yaw 0, pitch −0,44+0,215 sen(πt/1,12)−0,24 smoothstep(55,95,cuadro), iluminación de city.tscn, sin modificar el juego.
- body_contact.gd comunica la parte apoyada. En sync un muslo separado ya no frena el torso ni decide su marca. La amortiguación vuelve a 1,05 al perder apoyo. Solo afecta grupos con cortes. Repetidos ragdoll (también Vulkan) y blast con los mismos resultados finales, 53 charcos. Pasaron hitbox_animation_sync (64.800 muestras), segment_meshes (709.535 vértices, cero errores), launcher_audio (cero voces sin peatones, primero al paso 68 con 8). Sin escucha subjetiva.
- Seis explosiones, tests/blast.gd sin capturas ni VSync, RX 6600 a 1920×1080 Alto escala 1, 900 cargados y 110 bajas. Base inicial 96,76 FPS p95 15,947 ms y repetición en copia 92,57 p95 16,492. Primer registro en copia ref1 no disponible por ruta relativa. C previa 87,31, 95,35 y 98,73. Final 97,26 FPS p95 16,447 ms, pico de física 53,78 ms contra 46,05 y 49,86 en base. Variabilidad entre corridas, sin evidencia de mejora sostenida ni de 120 FPS bajo estrés. Próximo, validar exportaciones locales, revisar diff y registrar cierre antes de sellar y subir.

## Cierre funcional · 100 % de implementación y pruebas, pendiente sellado y push al escribir

- Base y último commit previo 301f955615ebb0166ec25df1d096250a4ea21326 en main. Identificar el commit de entrega con `git log -1 --format="%H %s" -- PROGRESO_FISICAS.md`. El SHA se genera al confirmar este mismo archivo. Candidata 1.099 según scripts/stamp_version.py. No hay cambios de arquitectura de renderizado, modelos, cantidad, controles, curvas, radio, gravedad ni umbrales de separación. AGENTS.md registra la transferencia y las máscaras. No se cambió crowd.gd porque ya suministra pose, fase, velocidad y giro.
- Exportaciones locales con plantillas 4.7.2 aprobadas antes de confirmar, EXE más PCK y Web sin dividir con build_info.json idéntico a la base antes del sellado, 24 recursos de audio verificados. El primer intento de PowerShell con Stop se interrumpió ante un aviso de .uid regenerado por el editor. Se repitió controlando códigos de salida y errores reales. El EXE inició y cerró tras 24 cuadros en escritorio privado Vulkan. Web preparado por scripts/prepare_web.mjs, pasó tests/web_dlc3_smoke.py con Chromium sin ventana, sin audio y WebGL2 SwiftShader. .godot/flight1098/webshot.py agregó puntería hacia la vereda y disparo sostenido en la copia temporal. Se vieron vuelos ante la fachada, nuevo impacto y contador 13 y 27. Avisos conocidos de oclusión deshabilitada y ReadPixels. Sin prueba en celular físico, sin benchmark web y sin garantía de ausencia de cruces en todas las combinaciones. No se pudo comprobar Astra High.
- No quedan defectos bloqueantes conocidos. Para retomar, verificar primero `git status -sb` y `git log -1 --oneline`. Si el commit ya coincide con origin/main, el trabajo está entregado. Si falta el sellado, ejecutar python scripts/stamp_version.py y exportar Windows y Web según AGENTS.md a .godot/flight1098/win/JugarCazador.exe e index.html en .godot/flight1098/web. Comprobar build_info.json de cada PCK con readPack de scripts/split_pck.mjs y tests/web_launcher_audio.mjs sobre index.pck. Luego node scripts/prepare_web.mjs .godot/flight1098/web, python tests/web_dlc3_smoke.py .godot/flight1098/web y abrir el EXE solo con tests/run_isolated_render.py, Dummy y --quit-after 24. Retirar solo .uid e importaciones no versionadas creadas por la exportación. Terminar con git push origin main. No consultar Actions ni Pages. La comparativa temporal queda local en .godot/flight1098/comparar.html.
