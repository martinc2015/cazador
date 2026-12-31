extends CanvasLayer
## Optional fictional arcade mode. No real-world weapon simulation.
const RANGE := 18.0
const STEP := 0.115
const LAUNCHER_DELAY := 1.15
# Economy / mobile / desktop medium / desktop high. Both the burst pools
# and the number of particles per burst are capped.
const BURST_LIMITS := [4,5,7,9]
const DROP_COUNTS := [12,22,40,62]
const MARK_LIMITS := [14,26,44,60]
const Graphics := preload("res://graphics.gd")
const PULSE := 0.11
const LIGHT_TIME := .059
const CONFIRM := 0.18
var hit := 0.0
var blaster := preload("res://arcade_blaster.gd").new()
var sound := AudioStreamPlayer.new()
var impact_sound := AudioStreamPlayer.new()
var launcher_sound := AudioStreamPlayer3D.new()
var tails: Array[AudioStreamPlayer3D] = []
var blast_bus := -1
var launch_sound := AudioStreamPlayer.new()
var launcher := preload("res://arcade_launcher.gd").new()
var selected := 1
var launcher_cooldown := 0.0
var _sfx_variant := 0
var graphics: Graphics
var detail := 0
var player: CharacterBody3D
var crowd: Node3D
var sight: RefCounted
var overlay: Control
var clock := 0.0
var flash := 0.0
var total := 0
var shots := 0
var effects: Array[CPUParticles3D] = []
var mists: Array[CPUParticles3D] = []
var red_mat := StandardMaterial3D.new()
var drop_mesh := SphereMesh.new()
var marks: Array[MeshInstance3D] = []
var mark_mesh := ArrayMesh.new()
var mark_by_serial := {}
var muzzle_light: OmniLight3D
var impacts: Array[CPUParticles3D] = []
var spark_mesh := BoxMesh.new()
var mist_shader := StandardMaterial3D.new()
var muzzle_light_t := 0.0
var _fx_warmed := false
var spare_drops: Array[CPUParticles3D] = []
var spare_mists: Array[CPUParticles3D] = []

func _reserve_fx() -> void:
	# Allocate CPU particle buffers before combat, outside the active pool counts.
	if detail <= 0 or not effects.is_empty() or not spare_drops.is_empty():
		return
	for i in BURST_LIMITS[detail]:
		_burst(Vector3(0,-100,0))
	spare_drops.assign(effects)
	spare_mists.assign(mists)
	effects.clear()
	mists.clear()
	for particle in spare_drops + spare_mists:
		particle.emitting = false
		particle.visible = false

func setup(p: CharacterBody3D, people: Node3D, settings: Graphics) -> void:
	player = p
	crowd = people
	graphics = settings
	sight = preload("res://pedestrian_sight.gd").new(crowd)
	layer = 1
	# Short original arcade effects with bounded overlapping tails.
	sound.stream = load("res://assets/audio/pulso.wav")
	sound.max_polyphony = 3
	sound.volume_db = -7.0
	add_child(sound)
	impact_sound.stream = preload("res://assets/audio/impacto.wav")
	impact_sound.max_polyphony = 3
	impact_sound.volume_db = -12.0
	add_child(impact_sound)
	launcher_sound.stream = preload("res://assets/audio/blast.wav")
	launcher_sound.volume_db = -9.0
	launcher_sound.unit_size = 11.
	# Keep each tail anchored at its own impact. Leave the music and
	# machine gun buses alone, including when entering/leaving the scene.
	if not OS.has_feature("web"):
		blast_bus = AudioServer.bus_count
		AudioServer.add_bus()
		AudioServer.set_bus_name(blast_bus,"CazadorBlast")
		var limiter := AudioEffectLimiter.new()
		limiter.ceiling_db = -4.
		AudioServer.add_bus_effect(blast_bus,limiter)
		launch_sound.bus = "CazadorBlast"
	for i in 5:
		var tail := launcher_sound if i==0 else AudioStreamPlayer3D.new()
		tail.stream = launcher_sound.stream
		tail.volume_db = -9.
		tail.unit_size = 11.
		tail.bus = launch_sound.bus
		crowd.add_child(tail)
		tails.append(tail)
	launch_sound.stream = preload("res://assets/audio/ignition.wav")
	launch_sound.volume_db = -8.0
	launch_sound.max_polyphony = 1
	add_child(launch_sound)
	red_mat.vertex_color_use_as_albedo = true
	red_mat.albedo_color = Color("#7a0d16")
	red_mat.roughness = 0.92
	red_mat.metallic = 0.0
	red_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	red_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	red_mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	mist_shader.vertex_color_use_as_albedo = true
	mist_shader.albedo_color = Color("#ffffff")
	mist_shader.roughness = 1.0
	mist_shader.metallic = 0.0
	mist_shader.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	mist_shader.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mist_shader.cull_mode = BaseMaterial3D.CULL_DISABLED
	mist_shader.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drop_mesh.radius = 0.046
	drop_mesh.height = 0.12
	drop_mesh.radial_segments = 8
	drop_mesh.rings = 2
	spark_mesh.size = Vector3(.010,.055,.010)
	var spark := StandardMaterial3D.new()
	spark.emission_enabled = true
	spark.emission = Color("#ffc26a")
	spark.emission_energy_multiplier = 2.6
	spark_mesh.material = spark
	_build_splatter()
	muzzle_light = OmniLight3D.new()
	muzzle_light.light_color = Color("#ffbf7a")
	muzzle_light.light_energy = 0.0
	muzzle_light.omni_range = 3.6
	muzzle_light.shadow_enabled = false
	muzzle_light.visible = false
	add_child(muzzle_light)
	overlay = Control.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)
	player.camera.add_child(blaster)
	blaster.setup(player)
	launcher.charge_duration = LAUNCHER_DELAY
	launcher.setup(player.camera,crowd,self)
	launcher.jet.bus = launch_sound.bus
	for voice in launcher.fx.sounds:
		voice.bus = launch_sound.bus
	launcher.burst_finished.connect(_launch_flash)
	_update_quality()
	overlay.draw.connect(_draw_hud)
	player.state_changed.connect(_control_changed)
	_control_changed(player.locked)

func _exit_tree():
	if blast_bus>=0 and AudioServer.get_bus_index("CazadorBlast")==blast_bus:
		AudioServer.remove_bus(blast_bus)

func _prewarm_fx() -> void:
	# Warm shaders/material paths without leaving pool entries that tests count.
	if detail <= 0:
		return
	_reserve_fx()
	var p := CPUParticles3D.new()
	p.emitting = false
	p.one_shot = true
	p.amount = 1
	p.mesh = drop_mesh
	p.material_override = red_mat
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	crowd.add_child(p)
	p.restart()
	p.emitting = true
	var m := CPUParticles3D.new()
	m.emitting = false
	m.one_shot = true
	m.amount = 1
	var q := QuadMesh.new()
	q.size = Vector2(.41,.41)
	m.mesh = q
	m.material_override = mist_shader
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	crowd.add_child(m)
	m.restart()
	m.emitting = true
	var s := CPUParticles3D.new()
	s.emitting = false
	s.one_shot = true
	s.amount = 1
	s.mesh = spark_mesh
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	crowd.add_child(s)
	s.restart()
	s.emitting = true
	# Warm the actual render paths in the camera frustum. The previous origin
	# could be behind a building; a culled emitter never compiles its pipeline.
	var warm_point: Vector3 = player.camera.global_position-player.camera.global_basis.z*2.
	for particle in [p,m,s]:
		particle.global_position = warm_point
		particle.scale = Vector3.ONE*.0001
	await get_tree().process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
	if is_instance_valid(p): p.queue_free()
	if is_instance_valid(m): m.queue_free()
	if is_instance_valid(s): s.queue_free()

static func detail_for(touch: bool, level: int, economy: bool) -> int:
	if touch:
		return 0 if economy or level == 0 else 1
	return clampi(level+1,0,3) if level > 0 else 0

func _update_quality() -> void:
	var next := detail_for(player.touch_mode,graphics.level,graphics.mobile_economy)
	launcher.set_detail(next if player.touch_mode else graphics.level)
	if next == detail:
		return
	detail = next
	blaster.set_detail(detail)
	if _fx_warmed:
		_reserve_fx()
	while effects.size() > BURST_LIMITS[detail]:
		effects.pop_front().queue_free()
	while mists.size() > BURST_LIMITS[detail]:
		mists.pop_front().queue_free()
	while marks.size() > MARK_LIMITS[detail]:
		var old: MeshInstance3D = marks.pop_front()
		_forget_mark(old)
		old.queue_free()

func _control_changed(value: bool) -> void:
	visible = value
	clock = 0.0
	flash = 0.0
	hit = 0.0
	muzzle_light_t = 0.0
	if is_instance_valid(muzzle_light):
		muzzle_light.visible = false
		muzzle_light.light_energy = 0.0
	if not value:
		sound.stop()
		impact_sound.stop()
		for tail in tails:
			tail.stop()
		launch_sound.stop()
		launcher.reset()
	blaster.visible = value and selected == 1
	launcher.visible = value and selected == 2
	blaster.reset()
	if is_instance_valid(overlay):
		overlay.queue_redraw()
	if value and not _fx_warmed:
		_fx_warmed = true
		_prewarm_fx()

func _physics_process(delta: float) -> void:
	if not is_instance_valid(player) or not player.locked or player.options_open:
		return
	_update_quality()
	clock = maxf(0.0,clock-delta)
	launcher_cooldown = maxf(0.,launcher_cooldown-delta)
	var fading := launcher.glare>0.
	launcher.advance(delta)
	if selected == 2 or fading or launcher.glare>0.:
		overlay.queue_redraw()
	if muzzle_light_t > 0.0:
		muzzle_light_t = maxf(0.0,muzzle_light_t-delta)
		muzzle_light.light_energy = .82 * (muzzle_light_t / LIGHT_TIME)
		muzzle_light.visible = muzzle_light_t > 0.0
	if flash > 0.0 or hit > 0.0:
		flash = maxf(0.0,flash-delta)
		hit = maxf(0.0,hit-delta)
		overlay.queue_redraw()
	var firing: bool = player.touch_mode or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	if firing and clock <= 0.0:
		if selected == 1:
			clock = STEP
			shoot()
		else:
			_launch_pulse()

func _unhandled_input(event: InputEvent) -> void:
	if not is_instance_valid(player) or not player.locked or player.options_open or player.touch_mode:
		return
	var next := 0
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_1:
			next = 1
		elif event.physical_keycode == KEY_2:
			next = 2
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		next = 3-selected
	if next != 0:
		select_tool(next)
		get_viewport().set_input_as_handled()

func select_tool(next: int) -> void:
	if next != selected and next in [1,2]:
		selected = next
		flash = 0.0
		blaster.reset()
		blaster.visible = player.locked and selected == 1
		launcher.visible = player.locked and selected == 2
		overlay.queue_redraw()

func _launch_pulse() -> void:
	if not player.locked or player.options_open or launcher_cooldown > 0.0 or launcher.active:
		return
	launcher_cooldown = LAUNCHER_DELAY
	shots += 1
	launch_sound.pitch_scale = randf_range(.92,1.07)
	launch_sound.play()
	launcher.launch()

func _launch_flash(at: Vector3) -> void:
	launcher_sound = tails.pop_front()
	tails.append(launcher_sound)
	launcher_sound.global_position = at
	launcher_sound.pitch_scale = randf_range(.89,1.06)
	launcher_sound.play()
	overlay.queue_redraw()

func _spray(at: Vector3,v: Vector3,serial: int):
	_burst(at,true)
	var p := effects.back() as CPUParticles3D
	p.direction = v.normalized()+Vector3.UP*.25
	p.initial_velocity_max = clampf(v.length()*.66,4.,10.)
	var surface: Dictionary = launcher.blast.ray(at,at+v.normalized()*3.5+Vector3.DOWN*1.3)
	if surface:
		launcher.fx.mark(surface.position,surface.normal,randf_range(.54,1.36),true)
	var ground: Dictionary = launcher.blast.ray(at,at+Vector3.DOWN*2.)
	if ground:
		_mark(ground.position+ground.normal*.015,serial)

func _body_hit(at: Vector3,v: Vector3,serial: int):
	var wall := absf(v.normalized().y)<.52
	var sample := preload("res://assets/audio/masonry.wav") if wall else preload("res://assets/audio/landing.wav")
	launcher.fx.play(at,sample,clampf(-34.+v.length(),-29.,-18.))
	_spray(at,v,serial+crowd.walkers.size())

func _target_pose(npc: Dictionary) -> Array[Vector3]:
	if crowd.defeated.has(npc.serial):
		var pose: Transform3D = crowd.fall_pose_current(npc)
		return [pose*Vector3(0,1.02,0),pose*Vector3(0,1.63,0),pose*Vector3(0,0.12,0)]
	return [sight.body_center(npc),sight.head_position(npc),sight.body_feet(npc)]

func candidate() -> Dictionary:
	var camera: Camera3D = player.camera
	var center := overlay.size*0.5
	var best: Dictionary = {}
	var best_distance := RANGE+1.0
	for npc: Dictionary in crowd.nearby + crowd.down_nearby:
		if not npc.get("adult",false):
			continue
		var points := _target_pose(npc)
		var point := points[0]
		var d := camera.global_position.distance_to(point)
		if d > RANGE or d >= best_distance or not camera.is_position_in_frustum(point):
			continue
		var h := camera.unproject_position(points[1])
		var f := camera.unproject_position(points[2])
		var width := maxf(8.0,h.distance_to(f)*0.24)
		if crowd.defeated.has(npc.serial):
			# Select the visible floor silhouette instead of its old upright rectangle.
			var near := Geometry2D.get_closest_point_to_segment(center,h,f)
			if center.distance_to(near) > maxf(9.0,width):
				continue
		else:
			var box := Rect2(h,Vector2.ZERO).expand(f).expand(camera.unproject_position(point)).grow_individual(width,4,width,4)
			if not box.has_point(center):
				continue
		var ray := PhysicsRayQueryParameters3D.create(camera.global_position,point,3)
		ray.exclude = [player.get_rid()]
		if not player.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			continue
		best = npc
		best_distance = d
	return best

func shoot() -> void:
	if not player.locked or player.options_open:
		return
	shots += 1
	flash = PULSE
	# Deterministic audio-only variation, independent of gameplay randomness.
	_sfx_variant = (_sfx_variant + 1) % 5
	sound.pitch_scale = [0.97,1.02,0.99,1.04,1.0][_sfx_variant]
	sound.play()
	_spawn_muzzle_light(blaster.fire())
	var npc := candidate()
	if not npc.is_empty():
		var cam_pos: Vector3 = player.camera.global_position
		var cam_dir: Vector3 = -player.camera.global_transform.basis.z.normalized()
		var hit_info: Dictionary = sight.classify_hit(npc,cam_pos,cam_dir)
		var point: Vector3 = hit_info.get("point",_target_pose(npc)[0])
		var result: Dictionary = crowd.receive_hit(npc,int(hit_info.get("zone",1)),int(hit_info.get("side",0)),cam_dir,point)
		var first: bool = bool(result.defeated_now)
		if first:
			total += 1
		hit = CONFIRM
		impact_sound.pitch_scale = [1.0,0.96,1.03,0.98,1.01][_sfx_variant]
		impact_sound.play()
		_burst(point,bool(result.already_down))
		var feet := Vector3(npc.render_pos.x,npc.floor_y+0.016,npc.render_pos.y)
		var on_ground: bool = first or bool(result.already_down)
		var stain: Vector3 = feet + npc.fall_axis * 0.75 if on_ground and npc.has("fall_axis") else Vector3(point.x,feet.y,point.z)
		_mark(stain,npc.serial)
	elif detail>0:
		var start: Vector3 = player.camera.global_position
		var ray := PhysicsRayQueryParameters3D.create(start,start-player.camera.global_basis.z*RANGE,3)
		ray.exclude = [player.get_rid()]
		var contact := player.get_world_3d().direct_space_state.intersect_ray(ray)
		if not contact.is_empty():
			_impact(contact.position,contact.normal)
	overlay.queue_redraw()

func _impact(pos: Vector3, normal: Vector3) -> void:
	var puff: CPUParticles3D
	if impacts.size() >= 4:
		puff = impacts.pop_front()
	else:
		puff = CPUParticles3D.new()
		puff.emitting = false
		puff.one_shot = true
		puff.explosiveness = .98
		puff.lifetime = .31
		puff.mesh = spark_mesh
		puff.particle_flag_align_y = true
		puff.initial_velocity_min = 1.5
		puff.initial_velocity_max = 3.6
		puff.spread = 70.
		puff.gravity = Vector3.DOWN*9.8
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		crowd.add_child(puff)
	impacts.append(puff)
	puff.amount = 5+detail*3
	puff.global_position = pos+normal*.02
	puff.direction = normal
	puff.restart()
	puff.emitting = true

func _spawn_muzzle_light(point: Vector3) -> void:
	if detail < 2 or not is_instance_valid(muzzle_light):
		return
	muzzle_light.global_position = point + (player.camera.global_position-point).normalized()*.023
	muzzle_light.light_energy = .95
	muzzle_light_t = LIGHT_TIME
	muzzle_light.visible = true

func _burst(point: Vector3, down := false) -> void:
	# Recycle a small ring, including during sustained fire.
	var p: CPUParticles3D
	if effects.size() >= BURST_LIMITS[detail]:
		p = effects.pop_front()
	elif not spare_drops.is_empty():
		p = spare_drops.pop_back()
	else:
		p = CPUParticles3D.new()
		p.emitting = false
		p.one_shot = true
		p.explosiveness = 0.98
		p.randomness = 0.34
		p.spread = 74.0
		p.gravity = Vector3(0,-9.8,0)
		p.damping_min = 1.4
		p.damping_max = 3.4
		p.angle_min = -180.0
		p.angle_max = 180.0
		p.scale_amount_min = 0.34
		p.scale_amount_max = 1.25
		p.particle_flag_align_y = true
		p.color_ramp = Gradient.new()
		p.color_ramp.colors = PackedColorArray([Color("#a1121d"),Color("#5a0a12")])
		p.mesh = drop_mesh
		p.material_override = red_mat
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		crowd.add_child(p)
	effects.append(p)
	p.visible = true
	p.emitting = false
	p.amount = DROP_COUNTS[detail]
	p.global_position = point
	p.lifetime = 0.96 if down else 0.68
	p.initial_velocity_min = 0.7 if down else 1.45
	p.initial_velocity_max = 3.0 if down else 4.6
	p.scale_amount_min = 0.24 if down else 0.30
	p.scale_amount_max = 1.0 if down else 1.18
	p.spread = 82.0 if down else 68.0
	p.direction = Vector3.UP + (point-player.camera.global_position).normalized() * 0.22 if down else (point-player.camera.global_position).normalized() + Vector3.UP * 0.65
	p.restart()
	p.emitting = true
	_spawn_mist(point,down)

func _spawn_mist(point: Vector3, down := false) -> void:
	if detail < 1:
		return
	var m: CPUParticles3D
	if mists.size() >= BURST_LIMITS[detail]:
		m = mists.pop_front()
	elif not spare_mists.is_empty():
		m = spare_mists.pop_back()
	else:
		m = CPUParticles3D.new()
		m.emitting = false
		m.one_shot = true
		m.explosiveness = 0.92
		m.randomness = 0.4
		m.spread = 52.0
		m.gravity = Vector3(0,-1.2,0)
		m.damping_min = 0.8
		m.damping_max = 2.0
		m.scale_amount_min = 0.4
		m.scale_amount_max = 1.1
		m.color_ramp = Gradient.new()
		m.color_ramp.colors = PackedColorArray([Color("#7a1820aa"),Color("#3a060b00")])
		m.mesh = QuadMesh.new()
		m.mesh.size = Vector2(.41,.41)
		m.material_override = mist_shader
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		crowd.add_child(m)
	mists.append(m)
	m.visible = true
	m.emitting = false
	m.amount = 4 if detail == 1 else (7 if detail == 2 else 10)
	m.global_position = point
	m.lifetime = 0.34 if down else 0.28
	m.initial_velocity_min = 0.25
	m.initial_velocity_max = 1.1 if down else 1.7
	m.direction = Vector3.UP + (point-player.camera.global_position).normalized() * 0.12
	m.restart()
	m.emitting = true

func _build_splatter() -> void:
	# A single shared surface includes the scalloped edge and satellite drops.
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_normal(Vector3.UP)
	for i in 32:
		var angle := i * 2.4
		var offset := Vector3(cos(angle),0,sin(angle)) * (0.56 + 0.19*sin(i*4.7)) if i else Vector3.ZERO
		var count := 6 if i else 36
		var radius := (0.03 + 0.014*(i%4)) if i else 0.4
		for j in count:
			surface.set_color(Color("#4b090f"))
			surface.add_vertex(offset)
			for k: int in [j,j+1]:
				var a := TAU*k/count
				var r := radius if i else radius*(1.0+0.18*sin(7*a)+0.11*cos(11*a))
				surface.set_color(Color("#7c121c"))
				surface.add_vertex(offset + Vector3(cos(a),0,sin(a))*r)
	mark_mesh = surface.commit()

func _forget_mark(mark: MeshInstance3D) -> void:
	var old: int = mark.get_meta("serial",-1)
	if mark_by_serial.get(old) == mark:
		mark_by_serial.erase(old)
	if mark.has_meta("spread"):
		(mark.get_meta("spread") as Tween).kill()

func _mark(pos: Vector3, serial: int) -> void:
	var mark: MeshInstance3D = mark_by_serial.get(serial)
	var volume := 1.0
	if is_instance_valid(mark):
		# One bounded, slowly spreading stain per actor, not one mesh per shot.
		marks.erase(mark)
		volume = minf(3.4 if detail >= 2 else 2.4,float(mark.get_meta("volume",1.0))+0.22)
		_forget_mark(mark)
	else:
		if marks.size() >= MARK_LIMITS[detail]:
			mark = marks.pop_front()
			_forget_mark(mark)
		else:
			mark = MeshInstance3D.new()
			mark.mesh = mark_mesh
			mark.material_override = red_mat
			mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			crowd.add_child(mark)
		mark.global_position = pos
		mark.rotation.y = serial * 2.4
		mark.scale = Vector3(0.28,1,0.2)
	marks.append(mark)
	mark.set_meta("serial",serial)
	mark.set_meta("volume",volume)
	mark_by_serial[serial] = mark
	var spread := mark.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	mark.set_meta("spread",spread)
	spread.tween_property(mark,"scale",Vector3(1.45*volume,1,0.95*volume),0.55)

func _draw_hud() -> void:
	var font := ThemeDB.fallback_font
	var center := overlay.size*0.5
	var origin := Vector2(24,overlay.size.y-88)
	if player.touch_mode:
		origin.y = 72
	var width := 247. if not player.touch_mode else 220.
	overlay.draw_rect(Rect2(origin,Vector2(width,62)),Color("#101820e3"))
	overlay.draw_rect(Rect2(origin,Vector2(3,62)),Color("#ffba61"))
	overlay.draw_string(font,origin+Vector2(17,21),"DLC3     /     DISTRITO  01",HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color("#cad5da"))
	overlay.draw_string(font,origin+Vector2(16,51),"%03d"%total,HORIZONTAL_ALIGNMENT_LEFT,-1,26,Color.WHITE)
	for i in 3:
		var pos := origin+Vector2(88+7*i,36)
		overlay.draw_rect(Rect2(pos,Vector2(4,13)),Color("#ffbd68"))
		overlay.draw_line(pos+Vector2(2,0),pos+Vector2(2,-3),Color("#ffbd68"),2.)
	overlay.draw_string(font,origin+Vector2(117,51),"KO",HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color.WHITE)
	if player.touch_mode:
		overlay.draw_string(font,origin+Vector2(157,48),"AUTO",HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("#ffbd68"))
	else:
		var label := "1 · RÁFAGA" if selected == 1 else ("2 · RECARGA" if launcher_cooldown > 0.0 else "2 · LANZADOR")
		overlay.draw_string(font,origin+Vector2(146,48),label,HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("#ffbd68"))
	if launcher.glare>0.:
		overlay.draw_rect(Rect2(Vector2.ZERO,overlay.size),Color(1.,.84,.56,launcher.glare))
	if selected==2:
		return
	var energy := flash/PULSE
	for direction in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		var inner: Vector2 = center+direction*(5+energy*4)
		var outer: Vector2 = inner+direction*8
		overlay.draw_line(inner,outer,Color("#091626df"),4,true)
		overlay.draw_line(inner,outer,Color.WHITE,2,true)
		if hit > 0.0:
			var diagonal: Vector2 = direction.rotated(PI/4.0)
			overlay.draw_line(center+diagonal*9,center+diagonal*18,Color(1,0.21,0.31,hit/CONFIRM),3,true)
