extends RefCounted
## Fixed shader ABI: named bones, two dominant weights, fabric in UV2,
## relative blink displacement in CUSTOM0. Conversion has no runtime cost.
const BONES := ["pelvis", "spine", "head", "thigh_l", "calf_l", "foot_l", "upperarm_l", "lowerarm_l", "hand_l", "thigh_r", "calf_r", "foot_r", "upperarm_r", "lowerarm_r", "hand_r"]
const LEVELS := ["cerca", "medio", "lejos"]

func failure(message: String) -> Dictionary:
	return {"ok": false, "error": message}

func convert(path: String, style: int, fabric: int, output: String) -> Dictionary:
	if style < 0 or style >= 20 or fabric < -1 or fabric > 6:
		return failure("Style/fabric outside shader ABI")
	var state := GLTFState.new()
	state.handle_binary_image = GLTFState.HANDLE_BINARY_DISCARD_TEXTURES
	state.use_named_skin_binds = true
	var doc := GLTFDocument.new()
	print("[GLTF] loading ", path)
	var err := doc.append_from_file(path, state)
	if err != OK:
		return failure("GLTF load failed: %s" % err)
	print("[GLTF] loaded; generating scene")
	var scene := doc.generate_scene(state)
	if scene == null:
		return failure("GLTF scene generation failed")
	var converted := {}
	for node in scene.find_children("*", "MeshInstance3D", true, false):
		var level := ""
		for suffix in LEVELS:
			if String(node.name).ends_with("_" + suffix):
				level = suffix
		if level.is_empty() or converted.has(level):
			scene.free()
			return failure("Author exactly one skinned mesh per LOD: *_cerca, *_medio, *_lejos")
		var result := convert_mesh(node, style, fabric, level == "cerca")
		if not result.ok:
			scene.free()
			return result
		converted[level] = result.mesh
	scene.free()
	if converted.size() != 3:
		return failure("Three authored LODs required; triangle dropping is not supported")
	var previous := 2147483647
	for level in LEVELS:
		var mesh: ArrayMesh = converted[level]
		var triangles: int = mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size() / 3
		if triangles >= previous:
			return failure("LOD triangle counts must strictly decrease")
		previous = triangles
	var absolute := ProjectSettings.globalize_path(output)
	err = DirAccess.make_dir_recursive_absolute(absolute)
	if err != OK:
		return failure("Cannot create output directory: %s" % err)
	for level in LEVELS:
		var target := output.path_join("humano_%02d_%s.res" % [style, level])
		err = ResourceSaver.save(converted[level], target, ResourceSaver.FLAG_COMPRESS)
		if err != OK:
			return failure("ResourceSaver failed (%s): %s" % [err, target])
		print("[RES] saved ", target)
	return {"ok": true, "meshes": converted}

func convert_mesh(node: MeshInstance3D, style: int, fabric: int, near: bool) -> Dictionary:
	var skeleton := node.get_node_or_null(node.skeleton) as Skeleton3D
	if skeleton == null or node.skin == null:
		return failure("Missing skeleton/skin: " + String(node.name))
	var remap := PackedInt32Array()
	for bind in node.skin.get_bind_count():
		var name := String(node.skin.get_bind_name(bind))
		if name.is_empty():
			var bone := node.skin.get_bind_bone(bind)
			if bone < 0 or bone >= skeleton.get_bone_count():
				return failure("Invalid skin bind")
			name = skeleton.get_bone_name(bone)
		var canonical := BONES.find(name)
		if canonical < 0 or remap.has(canonical):
			return failure("Unknown/duplicate bone: " + name)
		remap.append(canonical)
	if remap.size() != BONES.size():
		return failure("All 15 canonical bones required")
	if not node.transform.is_equal_approx(Transform3D.IDENTITY):
		return failure("Apply mesh transforms before exporting " + String(node.name))
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = PackedVector3Array()
	out[Mesh.ARRAY_NORMAL] = PackedVector3Array()
	out[Mesh.ARRAY_TEX_UV] = PackedVector2Array()
	out[Mesh.ARRAY_TEX_UV2] = PackedVector2Array()
	out[Mesh.ARRAY_INDEX] = PackedInt32Array()
	var blink := PackedFloat32Array()
	var mesh := node.mesh as ArrayMesh
	if mesh == null:
		return failure("Expected ArrayMesh after scene generation")
	var blink_index := -1
	for i in mesh.get_blend_shape_count():
		if String(mesh.get_blend_shape_name(i)).to_lower() == "blink":
			blink_index = i
	for surface in mesh.get_surface_count():
		if mesh.surface_get_primitive_type(surface) != Mesh.PRIMITIVE_TRIANGLES:
			return failure("Only triangle surfaces supported")
		var a := mesh.surface_get_arrays(surface)
		var positions: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		var joints: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var indices: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var count := positions.size()
		if count == 0 or normals.size() != count or uv.size() != count or joints.size() != weights.size() or joints.size() not in [count * 4, count * 8] or indices.is_empty() or indices.size() % 3 != 0:
			return failure("Incomplete vertex streams: " + String(node.name))
		var authored: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2] if a[Mesh.ARRAY_TEX_UV2] != null else PackedVector2Array()
		if fabric == -1 and authored.size() != count:
			return failure("Authored fabric requires UV2")
		var morph := PackedVector3Array()
		if near and blink_index >= 0:
			morph = mesh.surface_get_blend_shape_arrays(surface)[blink_index][Mesh.ARRAY_VERTEX]
			if morph.size() != count:
				return failure("Blink stream does not match mesh")
		var offset: int = out[Mesh.ARRAY_VERTEX].size()
		var influences: int = joints.size() / count
		for v in count:
			if not positions[v].is_finite() or not normals[v].is_finite() or not uv[v].is_finite():
				return failure("Non-finite vertex stream")
			if not morph.is_empty() and not morph[v].is_finite():
				return failure("Non-finite blink stream")
			var ranked := []
			var total := 0.0
			for k in influences:
				var w := weights[v * influences + k]
				var joint := joints[v * influences + k]
				if not is_finite(w) or w < 0.0 or joint < 0 or joint >= remap.size():
					return failure("Invalid skin weight/index")
				total += w
				ranked.append([w, remap[joint]])
			if total < 0.00001:
				return failure("Unweighted vertex")
			ranked.sort_custom(func(x, y): return x[0] > y[0])
			var blend := roundi(255.0 * ranked[0][0] / (ranked[0][0] + ranked[1][0]))
			var part := roundi(authored[v].x * 8.0) if fabric == -1 else fabric
			if part < 0 or part > 6:
				return failure("Invalid authored fabric")
			out[Mesh.ARRAY_VERTEX].append(positions[v])
			out[Mesh.ARRAY_NORMAL].append(normals[v])
			out[Mesh.ARRAY_TEX_UV].append(uv[v])
			out[Mesh.ARRAY_TEX_UV2].append(Vector2(style * 256 + ranked[0][1] * 16 + ranked[1][1], part * 256 + blend))
			if near:
				var delta := morph[v] - positions[v] if not morph.is_empty() else Vector3.ZERO
				blink.append_array(PackedFloat32Array([delta.x, delta.y, delta.z]))
		for index in indices:
			if index < 0 or index >= count:
				return failure("Index outside vertex array")
			out[Mesh.ARRAY_INDEX].append(index + offset)
	var result := ArrayMesh.new()
	var flags := 0
	if near:
		out[Mesh.ARRAY_CUSTOM0] = blink
		flags = Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out, [], {}, flags)
	print("[MESH] ", node.name, " bones=", remap, " vertices=", out[0].size(), " triangles=", out[12].size()/3, " blink=", blink_index >= 0)
	return {"ok": true, "mesh": result}
