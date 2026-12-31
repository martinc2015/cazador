# Cazador

Juego de acción arcade en primera persona. Arranca en la portada de Buenos Aires con Jugar y Configuración, sin selección de modos.

## Abrirlo

**Windows exportado:** extraé el ZIP completo y ejecutá `JugarCazador.exe`. Dejá su archivo PCK en la misma carpeta.

**Desde el repositorio:** ejecutá `JugarCazador.cmd`. Busca Godot 4.7.2 junto al proyecto o en el PATH; acepta también `GODOT_EXE`. Importa los recursos antes de abrirlo.

**Exportar:** con Godot y las plantillas correspondientes, ejecutá `godot --headless --path . --export-release Windows ../Cazador-Windows/JugarCazador.exe`.

- WASD o flechas para caminar; ratón para mirar.
- Shift para correr, Ctrl o C para agacharte y Espacio para saltar.
- Esc abre la pausa; F2 permite elegir la calidad gráfica.
- En PC, 1 selecciona la ráfaga y 2 el lanzador arcade de pulsos visuales; la ruedita alterna ambos. En la partida, el indicador muestra la recarga del lanzador. En opciones, las teclas numéricas conservan su función de calidad gráfica.
- En el navegador, hacé clic si necesitás activar el ratón y el audio.
- En la pausa podés continuar, configurar o reiniciar la partida.

## Opciones gráficas

Mantené **Ctrl** (o **C**) para agacharte. En web usá **C** si Ctrl + W está reservado por el navegador.

**Espacio** salta. En el celu caminás despacio automáticamente (calidad Baja de inicio): arrastrá un dedo para mirar y cambiar de dirección.

F2 abre las opciones y libera el ratón. Elegí Bajo, Medio o Alto con un clic o con las teclas 1, 2 y 3. Para cerrar las opciones, usá Esc o Volver. El perfil inicial es Auto: en PC se elige Bajo, Medio o Alto según la GPU activa, CPU y memoria disponibles, con reducción si los FPS se mantienen bajos. Si el navegador oculta la GPU, se usa Bajo por seguridad. En móvil se mantiene la adaptación por tiempo de fotograma. Los cambios se aplican al instante y cada plataforma guarda su preferencia. En el navegador la persistencia requiere almacenamiento local.

Windows usa Forward+ con respaldo de compatibilidad. Alto habilita oclusión ambiental en Forward+. El navegador usa WebGL 2.0 y límites propios de iluminación, sombras, antialiasing, filtrado de texturas y distancias de detalle. El objetivo es 120 FPS a 1080p en equipos compatibles. La sincronización de pantalla y el navegador pueden limitar la frecuencia.

## Materiales y rendimiento

Ciudad y carteles generados por código. Peatones derivados de MakeHuman (CC0), con tres niveles de detalle. Las referencias de `imagenes/` no se usan como texturas. Lotes MultiMesh por zona y alcance de sombras según el perfil.

Al cargar el mapa se calculan 22 recorridos compartidos con desvíos alrededor de edificios, árboles y mobiliario. Los peatones anticipan los cruces con sus vecinos y se apartan dentro del espacio libre. Podés atravesarlos sin frenarte. Los edificios y límites de la ciudad siguen siendo sólidos.

Para verificar importación y movimiento sin abrir una ventana:

```shell
godot --headless --path . --editor --import --quit
godot --headless --path . --script res://tests/smoke.gd
godot --headless --audio-driver Dummy --path . --script res://tests/dlc3.gd
godot --headless --audio-driver Dummy --path . --script res://tests/navigation.gd
godot --headless --audio-driver Dummy --path . --script res://tests/direct_start.gd
```
