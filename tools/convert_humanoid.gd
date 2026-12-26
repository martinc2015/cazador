extends SceneTree
# Converts a rigged GLB (15 bones, same names) into Sano people .res format.
# Usage: godot --headless --path project --script tools/convert_humanoid.gd -- <glb> <style_index> <fabric>
func _initialize():
	call_deferred("run")

func run():
	var args = OS.get_cmdline_user_args()
	if args.size() < 3:
		printerr("usage: <glb> <style_index> <fabric>")
		quit(1)
		return
	var glb_path = args[0]
	var style_index = int(args[1])
	var fabric = int(args[2])
	var out_dir = args[3] if args.size() > 3 else "user://generated/"
	var state = GLTFState.new()
	var doc = GLTFDocument.new()
	state.handle_binary_image = GLTFState.HANDLE_BINARY_EMBED_AS_BASISU
	var err = doc.append_from_file(glb_path, state)
	if err != OK:
		printerr("GLTF load failed: ", err)
		quit(1)
		return
	# find mesh
	var mesh: ArrayMesh = null
	for m in state.get_meshes():
		var src = m.mesh
		if src == null:
			continue
		if src is ArrayMesh:
			mesh = src
		elif src is ImporterMesh:
			mesh = src.get_mesh()
		else:
			mesh = src
		if mesh != null:
			break
	if mesh == null:
		printerr("No mesh")
		quit(1)
		return
	var a = mesh.get_surface_arrays(0)
	# expected: 0 pos,1 normal,4 uv,10 joints,11 weights,12 indices
	var pos: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var norm: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var joints = a[Mesh.ARRAY_BONES]
	var weights = a[Mesh.ARRAY_WEIGHTS]
	var indices: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	if uv == null or uv.size() == 0:
		uv = PackedVector2Array()
		uv.resize(pos.size())
		for i in pos.size():
			uv[i] = Vector2(0.5, 0.5)
	if joints == null:
		printerr("No joints")
		quit(1)
		return
	print("verts=", pos.size(), " indices=", indices.size())
	# build packed arrays
	var colors = PackedColorArray()
	colors.resize(pos.size())
	var blink = PackedFloat32Array() # CUSTOM0 rgb float per vertex
	blink.resize(pos.size()*3)
	for j in pos.size():
		var j0 = int(joints[4*j])
		var j1 = int(joints[4*j+1])
		var w0 = float(weights[4*j])
		var w1 = float(weights[4*j+1])
		var bw = roundi(255.0 * w0 / maxf(0.0001, w0+w1))
		colors[j] = Color8(j0, j1, bw, fabric)
		blink[3*j] = 0.0; blink[3*j+1] = 0.0; blink[3*j+2] = 0.0
	# make 3 LODs by stride decimation (placeholder but valid)
	var lods = {"cerca":1, "medio":3, "lejos":6}
	for suffix in lods.keys():
		var step = lods[suffix]
		var idx2: PackedInt32Array = PackedInt32Array()
		# simple decimation: keep every Nth triangle
		var t = 0
		while t + 2 < indices.size():
			if step == 1 or (int(t/3) % step) != 0:
				idx2.append(indices[t]); idx2.append(indices[t+1]); idx2.append(indices[t+2])
			t += 3
		if idx2.size() < 3:
			idx2 = indices
		# reverse winding not needed? keep as-is
		var out = []
		out.resize(Mesh.ARRAY_MAX)
		out[Mesh.ARRAY_VERTEX] = PackedVector3Array()
		out[Mesh.ARRAY_NORMAL] = PackedVector3Array()
		out[Mesh.ARRAY_TEX_UV] = PackedVector2Array()
		out[Mesh.ARRAY_TEX_UV2] = PackedVector2Array()
		var morph := PackedFloat32Array()
		var remap = {}
		for t2 in idx2.size():
			var j = idx2[t2]
			if not remap.has(j):
				remap[j] = remap.size()
				out[Mesh.ARRAY_VERTEX].append(pos[j])
				out[Mesh.ARRAY_NORMAL].append(norm[j])
				out[Mesh.ARRAY_TEX_UV].append(uv[j])
				var c = colors[j]
				out[Mesh.ARRAY_TEX_UV2].append(Vector2(style_index*256 + c.r8*16 + c.g8, c.a8*256 + c.b8))
				if suffix == "cerca":
					for axis in 3:
						morph.append(blink[3*j+axis])
			idx2[t2] = remap[j]
		out[Mesh.ARRAY_INDEX] = idx2
		var result = ArrayMesh.new()
		var flags = 0
		if suffix == "cerca":
			out[Mesh.ARRAY_CUSTOM0] = morph
			flags = Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out, [], {}, flags)
		var path = out_dir + "humano_%02d_%s.res" % [style_index, suffix]
		var save_err = ResourceSaver.save(result, path, ResourceSaver.FLAG_COMPRESS)
		print("saved ", path, " err=", save_err, " verts=", out[Mesh.ARRAY_VERTEX].size(), " tris=", idx2.size()/3)
	quit(0)
