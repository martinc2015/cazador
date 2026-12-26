extends SceneTree
## Benchmark DLC3 sin foco/ventana visible. Uso:
## Godot --path . --rendering-driver vulkan -- --output DIR --quality 2 --samples 600
## Intenta no robar foco (minimizada/sin foco). Si el SO/driver fuerza ventana, documentar.
func _initialize() -> void:
	call_deferred("run")

func _no_focus_window() -> void:
	var ds := DisplayServer
	# Best effort: no focus and offscreen so it renders without stealing focus.
	# Do NOT minimize: minimized windows can throttle rendering and distort results.
	if ds.has_method("window_set_flag"):
		ds.window_set_flag(ds.WINDOW_FLAG_NO_FOCUS, true)
		ds.window_set_flag(ds.WINDOW_FLAG_BORDERLESS, true)
	if ds.has_method("window_set_mode"):
		ds.window_set_mode(ds.WINDOW_MODE_WINDOWED)
	if ds.has_method("window_set_size"):
		ds.window_set_size(Vector2i(1920, 1080))
	if ds.has_method("window_set_position"):
		ds.window_set_position(Vector2i(-3200, -3200))

func _parse_args() -> Dictionary:
	var out := {"output":"","quality":2,"samples":600,"warmup":180,"seed":1020}
	var args := OS.get_cmdline_user_args()
	var i := 0
	while i < args.size():
		var a := str(args[i])
		if a == "--output" and i + 1 < args.size():
			out.output = args[i+1]; i += 2; continue
		if a == "--quality" and i + 1 < args.size():
			out.quality = int(args[i+1]); i += 2; continue
		if a == "--samples" and i + 1 < args.size():
			out.samples = int(args[i+1]); i += 2; continue
		if a == "--warmup" and i + 1 < args.size():
			out.warmup = int(args[i+1]); i += 2; continue
		if a == "--seed" and i + 1 < args.size():
			out.seed = int(args[i+1]); i += 2; continue
		i += 1
	return out

func _percentile(values: Array, p: float) -> float:
	if values.is_empty():
		return 0.0
	var sorted := values.duplicate()
	sorted.sort()
	var idx := int(clampf(round((sorted.size()-1)*p),0,sorted.size()-1))
	return float(sorted[idx])

func run() -> void:
	var cfg := _parse_args()
	var output := str(cfg.output)
	if output == "":
		push_error("Falta --output")
		quit(1)
		return
	_no_focus_window()
	Engine.max_fps = 0
	root.size = Vector2i(1920, 1080)
	await process_frame
	await process_frame
	var rid := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid,true)
	var city = load("res://city.tscn").instantiate()
	city.game_mode = "dlc3"
	city.graphics.desktop_start = int(cfg.quality)
	city.graphics.config_path = "user://test-shooter-no-config.cfg"
	root.add_child(city)
	city.graphics.desktop_auto = false
	city.apply_quality(int(cfg.quality))
	var player = city.player
	player.set_physics_process(false)
	player.set_process_input(false)
	player._set_locked_state(true)
	var crowd = city.get_node("Peatones")
	var action = city.get_node("Accion")
	crowd.set_physics_process(false)
	crowd.set_process(false)
	print("BENCH ", RenderingServer.get_video_adapter_name(), " | ", RenderingServer.get_current_rendering_method(), " | ", root.size, " | scale ", root.scaling_3d_scale, " | level ", city.graphics.level, " | walkers ", crowd.walkers.size())
	var views := [
		["inicio", Vector3(7.7,.146,21), .26, -.015],
		["cruce", Vector3(2,0,6.2), -.34, .085],
		["lateral", Vector3(-3.7,0,25), -1.13, -.18],
		["disparo", Vector3(7.7,.146,7.7), .91, -.04],
	]
	for i in 30:
		crowd._physics_process(1./60.)
		crowd.walk_time += 1./60.
	DirAccess.make_dir_recursive_absolute(output)
	var csv := "view,avg_fps,p1_fps,avg_ms,p95_ms,p99_ms,draw_calls,primitives,gpu_ms\n"
	for i in views.size():
		var v = views[i]
		player.position = v[1]
		player.rotation.y = v[2]
		player.head.rotation.x = v[3]
		for w in int(cfg.warmup):
			crowd._physics_process(1./60.)
			crowd.walk_time += 1./60.
			crowd._process(1./60.)
			await process_frame
		# sample
		var frame_ms: Array = []
		var gpu_ms: Array = []
		var draw_calls := 0
		var primitives := 0
		for s in int(cfg.samples):
			crowd._physics_process(1./60.)
			crowd.walk_time += 1./60.
			var t0 := Time.get_ticks_usec()
			crowd._process(1./60.)
			await process_frame
			var t1 := Time.get_ticks_usec()
			frame_ms.append(float(t1-t0)/1000.0)
			gpu_ms.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
			if s == int(cfg.samples)-1:
				draw_calls = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
				primitives = int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		var total := 0.0
		for ms in frame_ms: total += float(ms)
		var avg_ms := total / maxf(1.0, float(frame_ms.size()))
		var avg_fps := 1000.0 / maxf(0.001, avg_ms)
		var worst := frame_ms.duplicate(); worst.sort(); worst.reverse()
		var worst_n := maxi(1, int(worst.size() / 100))
		var worst_sum := 0.0
		for k in worst_n: worst_sum += float(worst[k])
		var p1_fps := 1000.0 / maxf(0.001, worst_sum / worst_n)
		var p95 := _percentile(frame_ms, 0.95)
		var p99 := _percentile(frame_ms, 0.99)
		var gpu_avg := 0.0
		for g in gpu_ms: gpu_avg += float(g)
		gpu_avg /= maxf(1.0, float(gpu_ms.size()))
		var line := "%s,%.2f,%.2f,%.3f,%.3f,%.3f,%d,%d,%.3f" % [v[0],avg_fps,p1_fps,avg_ms,p95,p99,draw_calls,primitives,gpu_avg]
		print(line)
		csv += line + "\n"
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		if img:
			img.save_png(output.path_join("view_%s.png" % v[0]))
	var f := FileAccess.open(output.path_join("bench.csv"), FileAccess.WRITE)
	if f:
		f.store_string(csv)
		f.close()
	print("BENCH_CSV=", output.path_join("bench.csv"))
	quit(0)
