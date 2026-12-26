# Evidencia local de DLC3: 40 perfiles

Capturas Vulkan reales en un escritorio privado de Windows que nunca se activ?.
Galer?a 1440?900, pose/c?mara/luces fijas; benchmark nativo 1920?1080, escala 1.0,
RX 6600, Forward+, VSync off, audio Dummy. Condiciones exactas: `conditions.json`.
No se captur? ni se control? el escritorio del usuario.

`pilot_comparison.png`: comparaci?n original/piloto anterior antes de ampliar.
`faces.png`, `blink.png`, `hair.png`, `hands_clothes.png`, `stride.png`: ejemplos
representativos del cat?logo final. Grupos ordenados de derecha a izquierda:
0, 1, 20, 21 (en hair: 2, 3, 22, 23). Se generaron 150 capturas de todos los grupos
con rostro, perfil, manos, cabello, ropa, parpadeo, LOD y cuatro fases de marcha.
Los originales completos permanecen en `.godot/dlc3-expansion/final40-review/`.
`hair_cards.png` conserva tambi?n la limitaci?n visible de las tarjetas de pelo
rizado en primer plano. No se afirma que se hayan reemplazado por hebras.

`district_high.png` / `district_ultra.png`: vistas del benchmark con los 900 NPC.
Los CSV finales live usan 600 cuadros por vista despu?s de 300 cuadros de warmup,
con la f?sica normal a 60 Hz y FX a la cadencia real. Se mide todo el intervalo
entre frame_post_draw; los CSV `frames_*` son de Alto y `ultra_frames_*` de Ultra.
La columna CPU l?gica corresponde al monitor de la ?ltima f?sica en modo live.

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

Ultra supera 60 FPS incluso en 1% low en estas cuatro vistas. Alto supera 120 FPS
de promedio, pero el peor 1% (cruce/disparo) todav?a queda ligeramente debajo del
objetivo: no se declara 120 FPS estrictamente estables. No hay garant?a para
otras c?maras, hardware, sesiones m?s largas ni carga externa del sistema.

Los CSV baseline_* son del punto de partida con 20 perfiles y m?trica de cuadro
completo corregida: stress determinista, 240 samples / 90 warmup. El intermedio
refined20_* registra la etapa anterior a 40. No son un A/B directo de los CSV live
finales: cambian el bucle de simulaci?n, los tiempos y el calentamiento de FX.
Los benchmarks hist?ricos que solo med?an espera de render sobreestimaban FPS.
