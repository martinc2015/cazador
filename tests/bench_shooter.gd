extends SceneTree
## For paired tests use seed 1020 in the test copy of crowd.setup on both builds.
## --resolution 1920x1080 --disable-vsync --script res://tests/bench_shooter.gd -- OUTPUT LEVEL SAMPLES
func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var output := args[0]
	var quality := int(args[1])
	var samples := int(args[2])
	Engine.max_fps = 0
	root.borderless = true
	root.size = Vector2i(1920,1080)
	await process_frame
	await process_frame
	var rid := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid,true)
	var city = load("res://city.tscn").instantiate()
	city.game_mode = "dlc3"
	city.graphics.desktop_start = quality
	city.graphics.config_path = "user://test-shooter-no-config.cfg"
	root.add_child(city)
	city.graphics.desktop_auto = false
	city.apply_quality(quality)
	var player = city.player
	player.set_physics_process(false)
	player.set_process_input(false)
	player._set_locked_state(true)
	var crowd = city.get_node("Peatones")
	var action = city.get_node("Accion")
	crowd.set_physics_process(false)
	crowd.set_process(false)
	print(RenderingServer.get_video_adapter_name()," ",RenderingServer.get_current_rendering_method()," ",root.size," x",root.scaling_3d_scale," level ",city.graphics.level," walkers ",crowd.walkers.size())
	var views := [
		[Vector3(7.7,.146,21),.26,-.015],
		[Vector3(2,0,6.2),-.34,.085],
		[Vector3(-3.7,0,25),-1.13,-.18],
		[Vector3(7.7,.146,7.7),.91,-.04]]
	for i in 30:
		crowd._physics_process(1./60.)
		crowd.walk_time += 1./60.
	for i in views.size():
		player.position = views[i][0]
		player.rotation.y = views[i][1]
		player.head.rotation.x = views[i][2]
		crowd._physics_process(0.0)
		crowd._process(0.0)
		for j in 20:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		if img.get_size() != Vector2i(1920,1080) or root.scaling_3d_scale != 1.0:
			push_error("Se requiere Full HD nativo")
			quit()
			return
		print("shot ",i," ",img.get_size()," ",img.save_png(output.path_join("view%d.png"%i)))
	if samples <= 0:
		player.position = views[0][0]
		player.rotation.y = views[0][1]
		player.head.rotation.x = views[0][2]
		crowd._physics_process(.0)
		crowd._process(.0)
		await physics_frame
		action.shoot()
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(output.path_join("view4.png"))
		await create_timer(.12).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(output.path_join("view5.png"))
		quit()
		return
	crowd.set_physics_process(true)
	crowd.set_process(true)
	var metrics := FileAccess.open(output.path_join("frames.csv"),FileAccess.WRITE)
	metrics.store_line("view,us,cpu_ms,gpu_ms,draws,primitives,vram_bytes,physics_ms")
	for i in [0,3,1]:
		player.position = views[i][0]
		player.head.rotation.x = views[i][2]
		var times := PackedFloat64Array()
		var last := Time.get_ticks_usec()
		var rows := PackedStringArray()
		for j in samples+180:
			player.rotation.y = views[i][1]+.26*sin(float(j)*TAU/samples)
			if i == 1 and j%16 == 0:
				action.shoot()
			await process_frame
			var now := Time.get_ticks_usec()
			var us := now-last
			last = now
			if j < 180:
				continue
			times.append(us)
			rows.append("%d,%d,%.4f,%.4f,%d,%d,%d,%.4f" % [i,us,RenderingServer.viewport_get_measured_render_time_cpu(rid),RenderingServer.viewport_get_measured_render_time_gpu(rid),RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED),Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000.])
		metrics.store_line("\n".join(rows))
		times.sort()
		print("view ",i," frame median ms ",times[int(samples/2)]*.001," p99 ",times[int(.99*samples)]*.001," ",rows[-1])
	metrics.close()
	quit()
