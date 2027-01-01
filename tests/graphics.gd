extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func press(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = down
		root.push_input(event, true)

func run() -> void:
	var city = load("res://city.tscn").instantiate()
	var graphics = city.graphics
	graphics.config_path = "user://profile-test-%s.cfg" % OS.get_process_id()
	root.add_child(city)
	await process_frame
	var crowd = city.get_node("Peatones")
	var ok: bool = graphics.read_level() == graphics.desktop_start and graphics.desktop_auto
	ok = check_perimeter(city.get_node("PerimetroVisual")) and ok
	ok = ok and check_airborne(city.district.airborne, [0, 34, 64, 88][graphics.desktop_start])
	graphics.section = "web_touch"
	ok = ok and graphics.read_level() == 0
	graphics.level = 1
	ok = ok and graphics.save_level() == OK and graphics.read_level() == 1
	graphics.section = "web"
	ok = ok and graphics.read_level() == graphics.desktop_start
	graphics.level = 0
	ok = ok and graphics.save_level() == OK
	graphics.section = "windows"
	ok = ok and graphics.read_level() == graphics.desktop_start
	for level in 4:
		press(KEY_F2)
		press(KEY_1 + level)
		await process_frame
		ok = ok and city.player.options_open and not city.player.locked
		ok = ok and graphics.read_level() == level and graphics.level == level
		ok = ok and crowd.walkers.size() == 900 and crowd.batches.size() == 120
		# District overrides the base desktop preset in Forward+.
		var advanced := RenderingServer.get_current_rendering_method()=="forward_plus"
		var lod: Vector3 = graphics.WINDOWS[level][7]
		var shadow: float = graphics.WINDOWS[level][1]
		if advanced and level>=2:
			lod = Vector3(8,28,82) if level==2 else Vector3(12,36,96)
			shadow = 104. if level==2 else 136.
		ok = ok and crowd.lod_distances == lod
		ok = ok and city.sun.directional_shadow_max_distance == shadow
		ok = ok and city.environment.ssao_enabled == (level>=1 and advanced)
		ok = ok and check_fill(city,level)
		var action = city.get_node("Accion")
		action._update_quality()
		ok = ok and action.launcher.fx.quality==level
		ok = ok and crowd.shared_material.get_shader_parameter("mip_bias") == graphics.WINDOWS[level][6]
		ok = ok and city.lamps[0].visible == (level > 0)
		ok = check_airborne(city.district.airborne, [0, 34, 64, 88][level]) and ok
		press(KEY_F2)
		ok = ok and paused and city.player.options_open and city.get_node("Pausa").options.visible
		press(KEY_ESCAPE)
		await process_frame
		ok = ok and not city.player.options_open
		print("quality ", level, " saved ", graphics.read_level(), " checks ",ok)
	press(KEY_F2)
	var opts = city.get_node("Pausa").options
	opts.select_auto()
	ok = ok and graphics.save_scale(.85)==OK
	var restored = load("res://graphics.gd").new()
	restored.config_path = graphics.config_path
	restored.read_level()
	ok = ok and is_equal_approx(restored.render_scale,.85)
	graphics.save_scale(0.)
	graphics.apply(city,graphics.level)
	ok = ok and graphics.desktop_auto and graphics.read_level() == graphics.desktop_start and city.desktop_quality != null
	opts.select_level(1)
	ok = ok and not graphics.desktop_auto and graphics.read_level() == 1 and city.desktop_quality == null
	press(KEY_ESCAPE)
	await process_frame
	graphics.section = "web"
	ok = ok and graphics.read_level() == 0
	ok = ok and check_adaptation() and check_desktop() and preload("res://tests/quality_hardware.gd").verify()
	graphics.web = true
	graphics.touch_web = true
	graphics.mobile_economy = true
	graphics.apply(city,0)
	ok = ok and is_equal_approx(root.scaling_3d_scale,.48)
	ok = ok and root.msaa_3d == Viewport.MSAA_DISABLED and not city.sun.shadow_enabled
	ok = ok and crowd.lod_distances == Vector3(3.2,8.5,27.0)
	ok = check_airborne(city.district.airborne, 0) and ok
	graphics.mobile_economy = false
	graphics.apply(city,1)
	ok = ok and check_fill(city,1)
	ok = ok and is_equal_approx(root.scaling_3d_scale,.77) and root.msaa_3d == Viewport.MSAA_DISABLED
	ok = check_airborne(city.district.airborne, 22) and ok
	graphics.apply(city,2)
	ok = ok and check_fill(city,2)
	ok = ok and is_equal_approx(root.scaling_3d_scale,.92) and root.msaa_3d == Viewport.MSAA_2X
	ok = check_airborne(city.district.airborne, 38) and ok
	graphics.apply(city,3)
	ok = ok and check_fill(city,3)
	ok = check_airborne(city.district.airborne, 50) and ok
	graphics.apply(city,0)
	ok = check_airborne(city.district.airborne, 0) and ok
	print("MOBILE TIER AND 3D SCALE: ", "OK" if ok else "FAIL")
	DirAccess.remove_absolute(graphics.config_path)
	quit(0 if ok else 1)

func check_airborne(visual: MultiMeshInstance3D, count: int) -> bool:
	if not is_instance_valid(visual):
		return count == 0
	return visual.visible == (count > 0) and visual.multimesh.visible_instance_count == count \
		and visual.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func check_adaptation() -> bool:
	const Mobile := preload("res://mobile_quality.gd")
	var ok := Mobile.start_tier(4,2.0) == 0 and Mobile.start_tier(4,4.0) == 1
	ok = ok and Mobile.start_tier(8,4.0) == 2 and Mobile.start_tier(8,8.0,"Adreno 750") == 3
	ok = ok and Mobile.start_tier(6,0.0) == 1
	var coach := Mobile.new()
	coach.tier = 3
	for i in 320:
		coach.update_frame(1.0/30.0)
	ok = ok and coach.tier == 2
	for i in 550:
		coach.update_frame(1.0/60.0)
	ok = ok and coach.tier == 2
	for i in 2500:
		coach.update_frame(1.0/60.0)
	ok = ok and coach.tier == 3
	coach.update_frame(2.0)
	return ok and coach.tier == 3 and coach.warm == Mobile.WARMUP

func check_desktop() -> bool:
	const Desktop := preload("res://desktop_quality.gd")
	var ok := Desktop.start_level("ANGLE (AMD Radeon RX 6600)",8,8.0) == 2
	ok = ok and Desktop.start_level("NVIDIA GeForce RTX 4060",12,8.0) == 2
	ok = ok and Desktop.start_level("NVIDIA GeForce GTX 1650",8,8.0) == 1
	ok = ok and Desktop.start_level("Intel UHD Graphics 620",4,8.0) == 0
	ok = ok and Desktop.start_level("ANGLE (Google SwiftShader)",16,32.0) == 0
	ok = ok and Desktop.start_level("Unknown",16,32.0) == 0
	ok = ok and Desktop.start_level("RTX 4060",4,8.0) == 1
	ok = ok and Desktop.start_level("RTX 4060",12,4.0) == 0
	var coach := Desktop.new()
	for i in 600:
		ok = ok and not coach.should_reduce(1.0/60.0)
	var reductions := 0
	for i in 310:
		reductions += int(coach.should_reduce(1.0/30.0))
	ok = ok and reductions == 1
	var up := Desktop.new()
	up.target = 30.
	var promotions := 0
	for i in 640:
		promotions += up.step(1./30.)
	ok = ok and promotions==1
	ok = ok and up.step(1.)==0 and up.weak_windows==0
	print("PC GPU CLASSIFICATION AND RUNTIME REDUCTION: ", "OK" if ok else "FAIL")
	return ok

func check_fill(city, level: int) -> bool:
	var fill := level == 1 or level == 2
	var env: Environment = city.environment
	return (is_equal_approx(env.tonemap_exposure, .95 if fill else .90)
		and (env.ambient_light_energy > .60 if fill else is_equal_approx(env.ambient_light_energy, .60 if level == 0 else .50))
		and is_equal_approx(city.sun.shadow_opacity, .86 if fill and city.graphics.web else 1.0))

func check_perimeter(backdrop: Node3D) -> bool:
	if not backdrop.find_children("*","CollisionObject3D",true,false).is_empty():
		return false
	var roads: MultiMesh = backdrop.get_node("CalzadasLejanas").multimesh
	# The dummy renderer returns identity for every instance transform.
	if DisplayServer.get_name() == "headless":
		return roads.instance_count == 4
	var boxes: Array[AABB] = []
	for i in roads.instance_count:
		var box := roads.get_instance_transform(i) * roads.mesh.get_aabb()
		if not is_zero_approx(box.end.y):
			return false
		boxes.append(box)
	for side in [Vector3.FORWARD,Vector3.RIGHT,Vector3.BACK,Vector3.LEFT]:
		for lane in range(-2,3):
			var p: Vector3 = side*104.01 + Vector3(-side.z,0,side.x)*lane*48 + Vector3.DOWN*.01
			if not boxes.any(func(box): return box.has_point(p)):
				return false
	return true
