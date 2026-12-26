extends SceneTree
## GPU gallery on the isolated test desktop; no input or application focus.
const Crowd = preload("res://crowd.gd")
func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	Engine.max_fps = 60
	root.size = Vector2i(1440,900)
	root.msaa_3d = Viewport.MSAA_4X
	var args := OS.get_cmdline_user_args()
	var output := args[0]
	DirAccess.make_dir_recursive_absolute(output)
	var expanded := args.has("expanded")
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#27303c")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("#dbe5f0")
	env.environment.ambient_light_energy = .62
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.add_child(env)
	for item in [[Vector3(-27,150,-12),1.55,Color("#fff0dc")],[Vector3(-42,-38,0),.8,Color("#b9d6ff")]]:
		var light := DirectionalLight3D.new()
		light.rotation_degrees = item[0]
		light.light_energy = item[1]
		light.light_color = item[2]
		world.add_child(light)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.current = true
	world.add_child(camera)
	var mat := Crowd.material()
	var frozen := Shader.new()
	frozen.code = mat.shader.code.replace("TIME", "2.35")
	mat.shader = frozen
	mat.set_shader_parameter("shooter",true)
	mat.set_shader_parameter("portrait",true)
	mat.set_shader_parameter("fine_detail",true)
	mat.set_shader_parameter("relief",load("res://assets/peatones/relieve.webp"))
	mat.set_shader_parameter("walk_time",0.0)
	mat.set_shader_parameter("fade_range",Vector2(-1,-.5))
	if expanded:
		mat.set_shader_parameter("walk",load("res://shooter/people/walk.res"))
		mat.set_shader_parameter("walk_frames",Crowd.Dlc3Catalog.FRAMES)
	var actors := Node3D.new()
	world.add_child(actors)
	var cases := [
		["body",.88,2.05,0.,.28,0.], ["face",1.62,.48,0.,.28,0.],
		["profile",1.62,.48,.9,.28,0.], ["hand",.82,.40,-.12,.28,.26],
		["blink",1.64,.40,0.,.28,0.],
		["hair",1.64,.53,-.6,.28,0.], ["clothes",1.18,.95,-.3,.28,0.],
		["mid",.88,2.05,-.25,.28,0.], ["far",.88,2.05,-.25,.28,0.],
		["mid_distance",.88,2.05,-.25,.28,0.,16.], ["far_distance",.88,2.05,-.25,.28,0.,38.],
		["stride0",.88,2.05,.9,0.,0.], ["stride1",.88,2.05,.9,.25,0.],
		["stride2",.88,2.05,.9,.5,0.], ["stride3",.88,2.05,.9,.75,0.]]
	var groups := [[0,0]]
	if expanded:
		groups = []
		for group in 10:
			groups.append([group*2,group*2+1,group*2+20,group*2+21] if Crowd.Dlc3Catalog.PROFILES.size() == 40 else [group*2,group*2+1])
	for group in groups:
		for c in cases:
			for child in actors.get_children():
				child.free()
			var level := 1 if String(c[0]).begins_with("mid") else (2 if String(c[0]).begins_with("far") else 0)
			for i in group.size():
				var style: int = group[i]
				var path := Crowd.mesh_asset(style,level) if not expanded and i == 0 else "res://shooter/people/humano_%02d_%s.res" % [style,["cerca","medio","lejos"][level]]
				var batch := MultiMesh.new()
				batch.transform_format = MultiMesh.TRANSFORM_3D
				batch.use_custom_data = true
				batch.mesh = load(path)
				batch.instance_count = 1
				batch.set_instance_transform(0,Transform3D.IDENTITY)
				batch.set_instance_custom_data(0,Color(c[4],1.,.12,0.))
				var model := MultiMeshInstance3D.new()
				model.multimesh = batch
				model.material_override = mat
				if not expanded and i == 1:
					model.material_override = mat.duplicate()
					model.material_override.set_shader_parameter("walk",load("res://shooter/people/walk.res"))
					model.material_override.set_shader_parameter("walk_frames",Crowd.Dlc3Catalog.FRAMES)
				if c[0] == "blink":
					model.material_override = model.material_override.duplicate()
					var variation := fposmod(.48*5.7+.48*.71+style*.37,1.)
					var period := 3.1+2.2*variation
					model.material_override.set_shader_parameter("walk_time",fposmod(.075-.48*period-style*.47,period))
					batch.set_instance_custom_data(0,Color(c[4],0.,.12,0.))
				actors.add_child(model)
				model.position.x = (i-(group.size()-1)*.5)*(.7 if c[0] == "hand" else maxf(c[2]*.52,.29))
				model.rotation.y = c[3]
			camera.size = (1.5 if expanded else .72) if c[0] == "hand" else c[2] * (1.8 if group.size() == 4 else 1.)
			camera.projection = Camera3D.PROJECTION_PERSPECTIVE if c.size() > 6 else Camera3D.PROJECTION_ORTHOGONAL
			camera.look_at_from_position(Vector3(c[5],c[1],-c[6] if c.size() > 6 else -4.),Vector3(c[5],c[1],0))
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(output.path_join("%02d_%s.png" % [group[0],c[0]]))
		print("CAPTURE group=",group)
	world.queue_free()
	await process_frame
	quit()
