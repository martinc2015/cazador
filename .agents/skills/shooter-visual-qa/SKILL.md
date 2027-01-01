---
name: shooter-visual-qa
description: Compará aspecto de edificios, calle y veredas en capturas repetibles de un escenario estático, sin entrar en una partida.
---
Tomá de AGENTS.md la versión efectiva de Godot y los dos renderizadores. Usá una escena neutral sin peatones, sonido ni lógica de partida. Registrá SHA, hora de luz, semilla, cámara, perfil, escala interna, resolución y renderizador. La misma captura de referencia no sirve para dos renderizadores distintos.

Para cambios de materiales o luz, guardá una vista desde la vereda y otra desde media distancia con igual transformación entre toma base y candidata. Elegí una zona de sombra y otra al sol antes de mirar resultados. Compará detalle legible en ambas, repetición del material, costuras y textura que parpadea a distancia. Separá cambios de luz y material en dos pasadas si coinciden.

Reportá pares PNG sin recortar, punto de cámara y descripción del cambio perceptible; documentá si el supuesto defecto no se reproduce. Un cambio de brillo promedio no prueba una mejora artística. No cambies exposición global si el problema se limita a una fachada.
