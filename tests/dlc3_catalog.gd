extends SceneTree
const Crowd = preload("res://crowd.gd")
var errors := 0
func check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		push_error(message)
func _initialize() -> void:
	call_deferred("run")
func pose(image: Image, bone: int, frame: int) -> Transform3D:
	var a := image.get_pixel(bone*3,frame)
	var b := image.get_pixel(bone*3+1,frame)
	var c := image.get_pixel(bone*3+2,frame)
	return Transform3D(Basis(Vector3(a.r,b.r,c.r),Vector3(a.g,b.g,c.g),Vector3(a.b,b.b,c.b)),Vector3(a.a,b.a,c.a))
func run() -> void:
	var city = load("res://city.tscn").instantiate()
	city.game_mode = "dlc3"
	city.crowd_route_seed = 1020
	root.add_child(city)
	await process_frame
	var crowd = city.get_node("Peatones")
	crowd.set_physics_process(false)
	crowd.set_process(false)
	check(crowd.variant_count == 40 and crowd.batches.size() == 120 and crowd.walkers.size() == 900,"40 profiles / three LOD / 900 NPCs")
	check(crowd.frame_count == 64,"64-frame IK palette")
	var seen := {}
	for npc in crowd.walkers:
		seen[npc.type] = true
		check(npc.type%20 == crowd._base_style_for(npc.serial),"Original appearance distribution retained")
		check(npc.pelo_corto == ((npc.type%20) in Crowd.SHORT_HAIR_STYLES),"Hair attribute matches geometry")
		check(is_equal_approx(Crowd.appearance_code(npc),npc.gait.a),"Abdomen/piercing/tattoo flags match instance shader data")
	check(seen.size() == 40,"Every profile represented")
	var image: Image = crowd.shared_material.get_shader_parameter("walk").get_image()
	check(image.get_width() == 45 and image.get_height() == 40*64,"Palette dimensions")
	var strides: Image = crowd.shared_material.get_shader_parameter("stride").get_image()
	check(strides.get_height() == 40*65,"Filtered stride dimensions")
	var triangles := [0,0,0]
	var worst_ground := 0.0
	var best_ground := 0.0
	for style in 40:
		var previous := 1000000
		var near: Array
		for level in 3:
			var mesh: ArrayMesh = crowd.batches[level*40+style].mesh
			var a := mesh.surface_get_arrays(0)
			var count: int = a[12].size()/3
			check(count < previous and count > 200,"Valid decreasing LOD counts")
			previous = count
			triangles[level] += count
			for v in a[0].size():
				check(a[0][v].is_finite() and a[1][v].is_finite(),"Finite geometry")
				check(int(a[5][v].x)/256 == style,"Per-vertex profile matches batch")
				var bones: int = int(a[5][v].x)%256
				check(bones/16<15 and bones%16<15,"Canonical bone indices")
				check(int(a[5][v].y)/256 in range(7),"Authored fabric preserved")
			if level == 0:
				near = a
				var blink: PackedFloat32Array = a[6]
				check(blink.size() == a[0].size()*3,"Blink stream aligned after simplification")
		var old: ArrayMesh = load(Crowd.mesh_asset(style%20,0))
		check(near[12].size() <= old.surface_get_array_index_len(0),"Near geometry budget reduced/preserved")
		var shoe_vertices := []
		for v in near[0].size():
			if int(near[5][v].y)/256 == 2:
				shoe_vertices.append(v)
		for frame in 64:
			var poses := []
			for bone in 15:
				poses.append(pose(image,bone,style*64+frame))
			var sole := INF
			for v in shoe_vertices:
				var code: Vector2 = near[5][v]
				var bones: int = int(code.x)%256
				var w := float(int(code.y)%256)/255.
				var point: Vector3 = (poses[bones/16]*near[0][v])*w+(poses[bones%16]*near[0][v])*(1.-w)
				sole = minf(sole,point.y)
			worst_ground = maxf(worst_ground,sole)
			best_ground = minf(best_ground,sole)
		check(strides.get_pixel(0,style*65).is_equal_approx(strides.get_pixel(0,style*65+64)),"Loop seam duplicates same rig frame zero")
	check(best_ground > -.002 and worst_ground < .02,"Feet remain on ground after quantization/LOD")
	var legacy := Crowd.new()
	check(legacy.variant_count == 20 and legacy.frame_count == 32 and not legacy.dlc3_models,"Other DLC defaults preserved")
	for style in 20:
		check(legacy.active_mesh_asset(style,0) == Crowd.mesh_asset(style,0),"Other DLCs use original assets")
	legacy.free()
	print("CATALOG: errors=",errors," profiles=",seen.size()," triangles=",triangles," sole range=",best_ground,"..",worst_ground)
	city.queue_free()
	await process_frame
	quit(1 if errors else 0)
