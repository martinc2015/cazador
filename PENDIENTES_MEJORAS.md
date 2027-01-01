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
