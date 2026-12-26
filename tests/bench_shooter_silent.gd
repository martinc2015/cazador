extends SceneTree
## Benchmark DLC3 sin foco/ventana visible. GPU real (no headless).
## Launch with tests/run_isolated_render.py on its private desktop.
## Godot arguments: --path . --disable-vsync --audio-driver Dummy
## --script res://tests/bench_shooter_silent.gd -- --output DIR --quality 2
## --samples 600 --warmup 300 --seed 1020 --live
func _initialize() -> void:
	call_deferred("run")

var _logf: FileAccess = null
func _log(msg: String) -> void:
	print(msg)
	if _logf:
		_logf.store_line(msg)
		_logf.flush()

func _no_focus_window() -> void:
	var ds := DisplayServer
	# No minimizar: puede distorsionar render/throttling. Offscreen + no focus.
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
	var out := {"output":"","quality":2,"samples":600,"warmup":180,"seed":1020,"live":false,
		"no_ssil":false,"no_ssr":false,"no_volfog":false,"msaa":-1,"shadow_atlas":-1,"shadow_range":-1}
	var args := OS.get_cmdline_user_args()
	var i := 0
	while i < args.size():
		var a := str(args[i])
		match a:
			"--live":
				out.live = true; i += 1; continue
			"--output":
				if i + 1 < args.size(): out.output = args[i+1]; i += 2; continue
			"--quality":
				if i + 1 < args.size(): out.quality = int(args[i+1]); i += 2; continue
			"--samples":
				if i + 1 < args.size(): out.samples = int(args[i+1]); i += 2; continue
			"--warmup":
				if i + 1 < args.size(): out.warmup = int(args[i+1]); i += 2; continue
			"--seed":
				if i + 1 < args.size(): out.seed = int(args[i+1]); i += 2; continue
			"--no-ssil":
				out.no_ssil = true; i += 1; continue
			"--no-ssr":
				out.no_ssr = true; i += 1; continue
			"--no-volfog":
				out.no_volfog = true; i += 1; continue
			"--msaa":
				if i + 1 < args.size(): out.msaa = int(args[i+1]); i += 2; continue
			"--shadow-atlas":
				if i + 1 < args.size(): out.shadow_atlas = int(args[i+1]); i += 2; continue
			"--shadow-range":
				if i + 1 < args.size(): out.shadow_range = int(args[i+1]); i += 2; continue
		i += 1
	return out

func _percentile(values: Array, p: float) -> float:
	if values.is_empty():
		return 0.0
	var sorted := values.duplicate()
	sorted.sort()
	var idx := int(clampf(round((sorted.size()-1)*p),0,sorted.size()-1))
	return float(sorted[idx])

func _save_csv(path: String, rows: Array) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if not f:
		return
	f.store_line("view,avg_fps,p1_fps,avg_frame_ms,p95_ms,p99_ms,draw_calls,primitives,gpu_ms_avg,cpu_render_ms_avg,cpu_logic_ms_avg,static_mem_mb,vram_mb,objects")
	for r in rows:
		f.store_line(r)
	f.close()

func run() -> void:
	var cfg := _parse_args()
	var output := str(cfg.output)
	if output == "":
		printerr("Falta --output")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(output)
	_logf = FileAccess.open(output.path_join("bench.log"), FileAccess.WRITE)
	_log("START " + str(Time.get_datetime_string_from_system()))
	_log("args=" + str(cfg))
	_no_focus_window()
	Engine.max_fps = 0
	root.size = Vector2i(1920, 1080)
	await process_frame
	await process_frame
	var rid := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid,true)
	_log("renderer=" + str(RenderingServer.get_video_adapter_name()) + " | " + str(RenderingServer.get_current_rendering_method()))
	_log("viewport=" + str(root.size) + " scale=" + str(root.scaling_3d_scale))
	var city = load("res://city.tscn").instantiate()
	city.game_mode = "dlc3"
	city.crowd_route_seed = int(cfg.seed)
	city.graphics.desktop_start = int(cfg.quality)
	city.graphics.config_path = "user://test-shooter-no-config.cfg"
	root.add_child(city)
	_log("scene_added")
	city.graphics.desktop_auto = false
	city.apply_quality(int(cfg.quality))
	# Optional A/B overrides for profiling.
	var env: Environment = city.environment
	if bool(cfg.no_ssil): env.ssil_enabled = false
	if bool(cfg.no_ssr): env.ssr_enabled = false
	if bool(cfg.no_volfog): env.volumetric_fog_enabled = false
	if int(cfg.msaa) >= 0:
		var msaa_map := {0: Viewport.MSAA_DISABLED, 2: Viewport.MSAA_2X, 4: Viewport.MSAA_4X, 8: Viewport.MSAA_8X}
		if msaa_map.has(int(cfg.msaa)):
			root.msaa_3d = msaa_map[int(cfg.msaa)]
	if int(cfg.shadow_atlas) > 0:
		RenderingServer.directional_shadow_atlas_set_size(int(cfg.shadow_atlas), false)
	if int(cfg.shadow_range) > 0:
		city.sun.directional_shadow_max_distance = float(cfg.shadow_range)
	_log("overrides ssil=" + str(env.ssil_enabled) + " ssr=" + str(env.ssr_enabled) + " volfog=" + str(env.volumetric_fog_enabled) + " msaa=" + str(root.msaa_3d))
	var player = city.player
	player.set_physics_process(false)
	player.set_process_input(false)
	player._set_locked_state(true)
	var crowd = city.get_node("Peatones")
	var action = city.get_node_or_null("Accion")
	if crowd == null or action == null or crowd.walkers.size() != 900:
		_log("INVALID: DLC3 scene/action/crowd failed to initialise")
		quit(1)
		return
	crowd.set_physics_process(bool(cfg.live))
	crowd.set_process(bool(cfg.live))
	_log("level=" + str(city.graphics.level) + " walkers=" + str(crowd.walkers.size()))
	var views := [
		["inicio", Vector3(7.7,.146,21), .26, -.015],
		["cruce", Vector3(2,0,6.2), -.34, .085],
		["lateral", Vector3(-3.7,0,25), -1.13, -.18],
		["disparo", Vector3(7.7,.146,7.7), .91, -.04],
	]
	for i in 30:
		crowd._physics_process(1./60.)
		crowd.walk_time += 1./60.
	var rows: Array = []
	var csv_path := output.path_join("bench.csv")
	for i in views.size():
		var v = views[i]
		_log("VIEW_START " + str(v[0]))
		player.position = v[1]
		player.rotation.y = v[2]
		player.head.rotation.x = v[3]
		var warm_shot := Time.get_ticks_usec()
		for w in int(cfg.warmup):
			# Steady-state FX must be warmed just like scene shaders. Cold-shot
			# behaviour is covered separately by the application prewarm path.
			if str(v[0]) == "disparo" and action and (Time.get_ticks_usec() >= warm_shot if cfg.live else w%8 == 0):
				action._burst(player.global_position-player.camera.global_transform.basis.z*2.,false)
				warm_shot = Time.get_ticks_usec()+int(action.STEP*1000000.)
			if not cfg.live:
				crowd._physics_process(1./60.)
				crowd.walk_time += 1./60.
				crowd._process(1./60.)
			await process_frame
		var frame_ms: Array = []
		var gpu_ms: Array = []
		var cpu_render_ms: Array = []
		var cpu_logic_ms: Array = []
		var draw_calls := 0
		var primitives := 0
		RenderingServer.viewport_set_measure_render_time(rid,true)
		await RenderingServer.frame_post_draw
		var previous_frame := Time.get_ticks_usec()
		var next_shot := previous_frame
		var raw_rows: Array[String] = ["frame,frame_ms,gpu_ms,cpu_logic_ms"]
		for s in int(cfg.samples):
			var cpu0 := Time.get_ticks_usec()
			if not cfg.live:
				crowd._physics_process(1./60.)
				crowd.walk_time += 1./60.
			var fire := Time.get_ticks_usec() >= next_shot if cfg.live else s%8 == 0
			if str(v[0]) == "disparo" and action and fire:
				action._burst(player.global_position - player.camera.global_transform.basis.z * 2.0, false)
				next_shot = Time.get_ticks_usec()+int(action.STEP*1000000.)
			if not cfg.live:
				crowd._process(1./60.)
			var cpu1 := Time.get_ticks_usec()
			await RenderingServer.frame_post_draw
			var t1 := Time.get_ticks_usec()
			frame_ms.append(float(t1-previous_frame)/1000.0)
			previous_frame = t1
			cpu_logic_ms.append(float(cpu1-cpu0)/1000.0 if not cfg.live else Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000.)
			cpu_render_ms.append(float(RenderingServer.viewport_get_measured_render_time_cpu(rid)))
			gpu_ms.append(float(RenderingServer.viewport_get_measured_render_time_gpu(rid)))
			raw_rows.append("%d,%.4f,%.4f,%.4f" % [s,frame_ms.back(),gpu_ms.back(),cpu_logic_ms.back()])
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
		var cpu_render_avg := 0.0
		for c in cpu_render_ms: cpu_render_avg += float(c)
		cpu_render_avg /= maxf(1.0, float(cpu_render_ms.size()))
		var cpu_logic_avg := 0.0
		for c in cpu_logic_ms: cpu_logic_avg += float(c)
		cpu_logic_avg /= maxf(1.0, float(cpu_logic_ms.size()))
		var static_mem_mb := float(Performance.get_monitor(Performance.MEMORY_STATIC)) / 1048576.0
		var vram_mb := float(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) / 1048576.0
		var objects := int(Performance.get_monitor(Performance.OBJECT_COUNT))
		var line := "%s,%.2f,%.2f,%.3f,%.3f,%.3f,%d,%d,%.3f,%.3f,%.3f,%.2f,%.2f,%d" % [v[0],avg_fps,p1_fps,avg_ms,p95,p99,draw_calls,primitives,gpu_avg,cpu_render_avg,cpu_logic_avg,static_mem_mb,vram_mb,objects]
		_log("RESULT " + line)
		var raw := FileAccess.open(output.path_join("frames_%s.csv" % v[0]),FileAccess.WRITE)
		raw.store_string("\n".join(raw_rows)+"\n")
		raw.close()
		rows.append(line)
		_save_csv(csv_path, rows)
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		if img:
			img.save_png(output.path_join("view_%s.png" % v[0]))
	_log("BENCH_CSV=" + csv_path)
	_log("DONE")
	if _logf:
		_logf.close()
	quit(0)
