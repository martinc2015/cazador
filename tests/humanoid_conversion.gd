extends SceneTree
## Headless regression: named skin remapping, dominant weights, complete pilot
## geometry/UV/attributes/blink and CPU skinning across all 32 walk samples.
const Converter = preload("res://tools/humanoid_converter.gd")
var errors := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		push_error(message)

func _initialize() -> void:
	call_deferred("run")

func vertex_key(a: Array, v: int) -> String:
	var p: Vector3 = a[0][v]
	var uv: Vector2 = a[4][v]
	return "%.5f,%.5f,%.5f/%.5f,%.5f/%d" % [p.x,p.y,p.z,uv.x,uv.y,int(a[5][v].y)/256]

func face_key(a: Array, start: int) -> String:
	var keys := [vertex_key(a,a[12][start]),vertex_key(a,a[12][start+1]),vertex_key(a,a[12][start+2])]
	var sorted := keys.duplicate()
	sorted.sort()
	var first := keys.find(sorted[0])
	return "%s|%s|%s" % [keys[first],keys[(first+1)%3],keys[(first+2)%3]]

func pose(image: Image, bone: int, frame: int) -> Transform3D:
	var a := image.get_pixel(bone*3,frame)
	var b := image.get_pixel(bone*3+1,frame)
	var c := image.get_pixel(bone*3+2,frame)
	return Transform3D(Basis(Vector3(a.r,b.r,c.r),Vector3(a.g,b.g,c.g),Vector3(a.b,b.b,c.b)),Vector3(a.a,b.a,c.a))

func skinned(point: Vector3, packed: Vector2, poses: Array) -> Vector3:
	var bones := int(packed.x) % 256
	var weight := float(int(packed.y) % 256) / 255.0
	return (poses[bones/16] * point) * weight + (poses[bones%16] * point) * (1.0-weight)

func named_weights() -> void:
	var root_node := Node3D.new()
	var skeleton := Skeleton3D.new()
	skeleton.name = "Rig"
	root_node.add_child(skeleton)
	for i in range(14,-1,-1):
		skeleton.add_bone(Converter.BONES[i])
	var node := MeshInstance3D.new()
	node.skeleton = NodePath("../Rig")
	root_node.add_child(node)
	node.skin = Skin.new()
	for i in 15:
		node.skin.add_bind(i,Transform3D.IDENTITY)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[0] = PackedVector3Array([Vector3.ZERO,Vector3.RIGHT,Vector3.UP])
	a[1] = PackedVector3Array([Vector3.FORWARD,Vector3.FORWARD,Vector3.FORWARD])
	a[4] = PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.UP])
	a[10] = PackedInt32Array([0,1,2,3, 0,1,2,3, 0,1,2,3])
	a[11] = PackedFloat32Array([.1,.2,.4,.3, .1,.2,.4,.3, .1,.2,.4,.3])
	a[12] = PackedInt32Array([0,1,2])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	node.mesh = mesh
	var converter := Converter.new()
	var result := converter.convert_mesh(node, 7, 1, true)
	check(result.ok, "Named-bone fixture converts")
	if result.ok:
		var uv2: Vector2 = result.mesh.surface_get_arrays(0)[5][0]
		check(int(uv2.x) == 7*256+12*16+11, "Remap by bone name; select strongest two weights, not first two")
		check(int(uv2.y) == 256+roundi(255.0*4.0/7.0), "Normalize and quantize dominant weights")
	skeleton.set_bone_name(0,"unsupported")
	check(not converter.convert_mesh(node,7,1,true).ok, "Reject unknown bones")
	root_node.free()

func run() -> void:
	named_weights()
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		print("Converter named-bone/weight regression: errors=",errors)
		quit(1 if errors else 0)
		return
	# Optional legacy round-trip comparison, not the intentionally refined catalog.
	var folder := args[0]
	var image: Image = load("res://assets/peatones/walk.res").get_image()
	var maximum_drift := 0.0
	var changed_normals := 0
	for level in Converter.LEVELS:
		var original: Array = load("res://assets/peatones/humano_00_%s.res" % level).surface_get_arrays(0)
		var path := folder.path_join("humano_00_%s.res" % level)
		check(ResourceLoader.exists(path), "Pilot exists: " + path)
		if not ResourceLoader.exists(path):
			continue
		var mesh: ArrayMesh = load(path)
		var pilot: Array = mesh.surface_get_arrays(0)
		check(mesh.get_surface_count() == 1, "One material batch per LOD")
		check(original[12].size() == pilot[12].size(), "Unchanged triangle budget: " + level)
		check(pilot[0].size() <= original[0].size(), "No additional vertices: " + level)
		var lookup := {}
		for v in original[0].size():
			lookup[vertex_key(original,v)] = v
		var correspondence := PackedInt32Array()
		for v in pilot[0].size():
			var key := vertex_key(pilot,v)
			check(lookup.has(key), "Vertex/UV/fabric preserved")
			if not lookup.has(key):
				quit(1)
				return
			var old: int = lookup[key]
			correspondence.append(old)
			check(pilot[5][v].x == original[5][old].x and int(pilot[5][v].y)/256 == int(original[5][old].y)/256, "Shader profile, bones and fabric preserved")
			# Legacy Color8 round-trip loses one weight unit on a few vertices.
			check(absf(pilot[5][v].y-original[5][old].y) <= 1.0, "Weight drift limited to one quantization unit")
			check(pilot[1][v].is_finite() and absf(pilot[1][v].length()-1.0)<.002, "Finite unit normals")
			if pilot[1][v].distance_to(original[1][old]) > .005:
				changed_normals += 1
			if level == "cerca":
				var blink: PackedFloat32Array = pilot[6].to_float32_array() if pilot[6] is PackedByteArray else pilot[6]
				var old_blink: PackedFloat32Array = original[6].to_float32_array() if original[6] is PackedByteArray else original[6]
				for axis in 3:
					check(absf(blink[v*3+axis]-old_blink[old*3+axis]) < .00001,"Relative blink preserved")
		# Same oriented triangles despite importer vertex reordering.
		var faces := {}
		for start in range(0,original[12].size(),3):
			var key := face_key(original,start)
			faces[key] = int(faces.get(key,0)) + 1
		for start in range(0,pilot[12].size(),3):
			var key := face_key(pilot,start)
			check(int(faces.get(key,0))>0,"Triangle topology and winding preserved")
			faces[key] = int(faces.get(key,0))-1
		for frame in 32:
			var poses := []
			for bone in 15:
				poses.append(pose(image,bone,frame))
			for v in pilot[0].size():
				var old := correspondence[v]
				maximum_drift = maxf(maximum_drift,skinned(pilot[0][v],pilot[5][v],poses).distance_to(skinned(original[0][old],original[5][old],poses)))
		print("Pilot ",level,": vertices=",pilot[0].size()," triangles=",pilot[12].size()/3)
	check(maximum_drift < .001, "Existing walk palette matches all 32 poses within 1 mm")
	check(changed_normals > 100, "Pilot carries revised normals")
	print("Conversion regression: errors=",errors," max_pose_drift=",maximum_drift," revised_normals=",changed_normals)
	quit(1 if errors else 0)
