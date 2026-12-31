extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func wait_for_session(previous: Node = null) -> Node:
	var deadline := Time.get_ticks_msec() + 5000
	while Time.get_ticks_msec() < deadline:
		var scene := current_scene
		if scene and scene != previous and scene.scene_file_path == "res://game_session.tscn" and scene.has_node("Distrito/Pausa"):
			return scene
		await process_frame
	return null

func run() -> void:
	var err := change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	check(err == OK, "No se abre el inicio configurado")
	await scene_changed
	await process_frame
	var menu := current_scene
	check(menu.scene_file_path == "res://start_menu.tscn", "Falta la portada")
	var image := menu.find_child("ImagenPortada", true, false) as TextureRect
	var play := menu.find_child("Jugar", true, false) as Button
	var settings := menu.find_child("Configuración", true, false) as Button
	check(image != null and image.texture != null and play != null and settings != null, "Portada y dos botones disponibles")
	check(not menu.has_node("Distrito") and menu.find_children("DLC*", "Button", true, false).is_empty(), "No entra a la ciudad sin Jugar ni aparecen DLC")
	check(play.get_global_rect().end.x < settings.get_global_rect().position.x, "Botones alineados sin solapamiento")
	settings.pressed.emit()
	check(menu.options.visible and play.disabled and settings.disabled, "Configuración abre y desactiva menú")
	menu.options.close()
	check(not menu.options.visible and not play.disabled and not settings.disabled and play.has_focus(), "Configuración vuelve al menú")
	play.pressed.emit()
	var session := await wait_for_session()
	check(session != null, "Jugar no llega a la partida")
	if not session:
		quit(1)
		return
	var city := session.get_node("Distrito")
	check(city.has_node("Peatones") and city.has_node("Accion"), "No se inicia el modo DLC3")
	await process_frame
	check(city.get_node("Explorador").locked, "Los controles no están activos")
	var hud := city.get_node("Pausa")
	check(hud.pause_panel.find_child("Reiniciar", true, false) != null, "Falta Reiniciar en pausa")
	hud._pause()
	check(paused, "No entra en pausa")
	hud._restart_game()
	await process_frame
	var new_session := await wait_for_session(session)
	check(new_session != null and new_session != session and not paused, "Reiniciar no vuelve a DLC3 directamente")
	if new_session:
		check(new_session.has_node("Distrito/Accion"), "Reinicio cambia de modo")
	if new_session:
		new_session.get_node("Musica").stop()
		new_session.get_node("Musica").stream = null
		await create_timer(0.18).timeout
		unload_current_scene()
		await process_frame
		await create_timer(0.1).timeout
	print("PORTADA, CONFIGURACIÓN, JUGAR Y REINICIO: %s" % ("OK" if failures == 0 else "%d fallas" % failures))
	quit(0 if failures == 0 else 1)
