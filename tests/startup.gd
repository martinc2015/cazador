extends SceneTree

func _initialize():
	call_deferred("run")

func stamp(label: String):
	print("LOAD ",label," ",Time.get_ticks_msec()," ms ",OS.get_static_memory_usage()/1048576," MiB peak ",OS.get_static_memory_peak_usage()/1048576)

func run():
	stamp("motor")
	change_scene_to_file("res://start_menu.tscn")
	await scene_changed
	await RenderingServer.frame_post_draw
	stamp("menu")
	if "--rest" in OS.get_cmdline_user_args():
		await create_timer(1.).timeout
	stamp("play")
	current_scene.play.pressed.emit()
	await scene_changed
	stamp("scene")
	while not current_scene.has_node("Distrito/Accion") or not current_scene.get_node("Distrito/Explorador").locked:
		await process_frame
	await RenderingServer.frame_post_draw
	stamp("control")
	print("LOAD tier ",current_scene.get_node("Distrito").graphics.level," ",current_scene.get_node("Distrito").graphics.device)
	current_scene.get_node("Musica").stop()
	current_scene.get_node("Musica").stream = null
	await create_timer(.18).timeout
	unload_current_scene()
	await create_timer(.25).timeout
	quit()
