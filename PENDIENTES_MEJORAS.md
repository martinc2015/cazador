# Cazador ? segunda etapa audiovisual
## Alcance
Trabajar en main exclusivamente sobre sonido corporal y sangre. Conservar potencia, trayectoria, da?o, controles, f?sica de los diez segmentos, explosi?n, portada y men?s. Objetivo de 120 FPS en RX 6600 a 1080p Alto. Windows y Web. Solo comprobaciones puntuales, privadas y mudas.

1. Reemplazar golpes huecos por masa amortiguada, humedad moderada, tela y arrastre. Leer contactos reales, velocidad relativa, masa, altura, parte y superficie (asfalto, cemento, tierra, pared, muebles, otros cuerpos). Agrupar impactos, variar muestras originales y limitar voces espaciales. Nada de golpes en vuelo.
2. Mantener abundancia con gotas grandes, medianas, microgotas y bruma breve. Gravedad, resistencia, estiramiento, colisi?n y proyecci?n direccional. Carmes? y bord? sin emisi?n ni rosa. Humedad, espesor y secado bajo luz, sombra y flash. Manchas irregulares adaptadas a pendientes y paredes, escurrimientos, rastros al deslizar, charcos limitados al reposo y conservaci?n al reactivar.
3. Reutilizar recursos y presupuestos por calidad y distancia. Verificar contactos, materiales, estabilidad, Windows y Web. Guardar avances y registrar errores, par?metros y siguiente paso tras cada bloque.

## Inicio
Git limpio en main, sincronizado con origin/main en e6b81b2. Sin cambios funcionales todav?a. Pr?ximo paso: localizar el disparador y las muestras de impacto en shooter/ragdoll.gd y arcade_action.gd. Las entradas siguientes actualizan el estado en orden cronol?gico.

## Diagn?stico
shooter/ragdoll.gd infer?a un golpe con un cambio de velocidad del torso de 3,6 m/s, incluso en vuelo. arcade_action.gd eleg?a landing.wav o masonry.wav seg?n la direcci?n, con 12 voces rotativas en shooter/detonation.gd. No hay generador activo en el juego. La sangre usaba esferas, quads sin sombreado y un abanico de tri?ngulos fijo. Pr?ximo paso: generar muestras originales y observar contactos de los diez cuerpos sin alterar el solver.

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
