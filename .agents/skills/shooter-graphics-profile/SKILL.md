---
name: shooter-graphics-profile
description: Medí costos y estabilidad de perfiles de renderizado de un escenario urbano neutral en Windows o WebGL2; distinguí GPU física de renderizado por software.
---
Tomá project.godot, graphics.gd, desktop_quality.gd y mobile_quality.gd como mapa: identificá renderizador efectivo, perfil elegido, origen automático o manual y si el usuario fijó una escala. No sobrescribas sus preferencias ni cambies los umbrales por un solo dispositivo.

Compará una única variable en una secuencia idéntica: misma calle vacía, cámara, resolución interna, tamaño de ventana y límite de FPS. Medí carga fría aparte de carga caliente. Alterná orden A/B y B/A en varias corridas; excluí el calentamiento idéntico, pausas, capturas y compilación inicial del tramo sostenido, pero informá los tirones iniciales por separado. Registrá muestras de tiempo real entre cuadros, no el reloj de simulación.

Informá mediana, p95 y p99 en ms, cantidad de muestras, llamadas de dibujo si accesibles y cómo se midieron. Para 120 FPS el presupuesto es 8,33 ms por cuadro: que la media entre en ese margen no garantiza estabilidad. Distinguir métricas del proceso, GPU y navegador; si faltan, marcarlas no medidas. No predigas los FPS de una RX 6600 desde SwiftShader, un entorno headless o un navegador emulado.
