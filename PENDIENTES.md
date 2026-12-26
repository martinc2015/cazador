# DLC3 Shooter ? avance verificado

Se retom? b37baca con un ?nico agente. No se public? nada.

## Cambios de esta continuaci?n

- Corregida animaci?n WebGL mediante el m?todo de matrices compatible. La interpolaci?n filtrada queda para Windows.
- Jardineras con hojas y movimiento natural, malla espec?fica compartida de 224 tri?ngulos en lugar de un ?rbol completo por maceta.
- Gotas m?s alargadas y de menor di?metro, con mayor definici?n. Se mantienen cantidad, persistencia y l?mites de manchas.
- Prueba de perfiles ampliada para incluir Ultra.
- Conservados los 900 peatones, los 20 perfiles, modelos MakeHuman, atributos y mec?nicas.

## Verificaci?n y compilaciones locales

Pruebas headless con audio Dummy aprobadas de DLC3, reacciones (200 ca?das), navegaci?n, gr?ficos incluidos los cuatro perfiles, DLC/DLC2 y controles. Chromium headless comprob? carga diferida, escena y renderizado de DLC3 en escritorio y emulaci?n t?ctil, incluido disparo autom?tico. Capturas web-False.png y web-True.png en .godot/shoot. Aviso del motor sobre culling no disponible en Web, sin error de script registrado.

Windows y Web compilados localmente en .godot/shoot/release/JugarCazando.exe y .godot/shoot/preview/index.html. La Web necesita servidor HTTP. No publicar sin autorizaci?n. Los bancos base.exe y next.exe son herramientas de medici?n, no el juego entregable.

## Rendimiento

RX 6600 y Ryzen 7 5800X, Forward+, 1920 ? 1080 nativos, VSync desactivado, 900 peatones. Mil cuadros medidos por vista despu?s de 180 cuadros de calentamiento. Semilla de rutas 1020 en copias de ensayo. CSV y PNG sin modificar permanecen en .godot/shoot/preWarm y .godot/shoot/optimized.

| Vista | FPS antes / despu?s | 1 % low antes / despu?s | GPU ms antes / despu?s | Draw calls antes / despu?s |
| --- | --- | --- | --- | --- |
| Inicio (0) | 111,6 / 142,9 | 61,5 / 82,4 | 8,60 / 6,67 | 631 / 401 |
| Cruce (3) | 62,4 / 116,1 | 44,7 / 68,1 | 15,72 / 8,29 | 619 / 372 |
| Disparo (1) | 55,8 / 136,3 | 40,0 / 79,2 | 17,59 / 7,02 | 706 / 346 |

FPS calculado sobre tiempo total. El 1 % low es la inversa de la media de los diez cuadros m?s lentos. El motor inform? alrededor de 660 MiB de memoria de v?deo despu?s. Pico RSS de la corrida optimized de 942,7 MiB. El RSS y el rendimiento fluct?an entre corridas. Conservar las corridas previas, incluida preHD con pausa de 1,214 s. final y finalWarm incluyeron comprobaciones concurrentes durante parte del trabajo y no se usan como resultado principal.

## Pendientes reales

- No se alcanzaron 120 FPS estables en todas las vistas ni en los 1 % lows. Queda optimizar el cruce y la entrega de cuadros sin reducir poblaci?n, resoluci?n ni calidad.
- Ultra se ejecut? y captur? correctamente, pero es sensiblemente m?s costoso. La medici?n ultraWarm previa a la malla definitiva de jardineras no describe el rendimiento final.
- Falta prueba en tel?fonos f?sicos y sesiones de larga duraci?n. La emulaci?n t?ctil comprueba funcionamiento, no rendimiento de un tel?fono.
- No se reemplaz? la topolog?a base MakeHuman por modelos nuevos ni se implement? un ragdoll esquel?tico completo. Permanecen las mejoras de shader, proporciones, materiales, marcha y ca?das ya implementadas.
- Conservar .godot/shoot y sus copias base/next al retomar. El banco reproducible est? en tests/bench_shooter.gd y el lanzador aislado local en .godot/shoot/run.py.
