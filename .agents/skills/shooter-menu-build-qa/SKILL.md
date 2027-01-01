---
name: shooter-menu-build-qa
description: Comprobá el arranque y la accesibilidad del menú con Godot y Chromium sin iniciar el combate ni publicar una build.
---
Leé AGENTS.md y revisá la prueba tests/menu_cover.gd antes de ejecutarla: para una auditoría de menú, usá solo los pasos que no inicien una partida. Identificá la escena start_menu.tscn y la ruta de configuración. Si la portada precarga el distrito, separá el costo de descarga del momento que el menú permite interacción.

Validá versión exacta de editor y plantillas, importación en copia aislada, errores de parseo y salida real; un arranque headless no valida imágenes ni interacción en navegador. En el navegador, verificá título y primer foco visible, navegación de teclado, apertura de Configuración, regreso por Escape y ausencia de doble activación. Probá tamaño móvil y giro de pantalla: los controles deben seguir visibles y el toque no debe disparar desplazamiento accidental. En controles dibujados dentro del canvas, verificá el efecto visible de cada acción en vez de asumir que el DOM contiene botones HTML.

Informá navegador y sistema reales, ventana de emulación si la hubo y qué no probaste. Conservá logs y capturas de fallos; no apruebes una build Windows por haber exportado un exe desde Linux. No hagas commit, push ni despliegues por ejecutar esta skill.
