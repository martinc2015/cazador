extends SceneTree
const Meshes := preload("res://shooter/segment_meshes.gd")
const PART := [0,0,1,4,5,5,2,3,3,8,9,9,6,7,7]
const PARENT := [-1,0,1,0,3,4,1,6,7,0,9,10,1,12,13]
func owner(uv: Vector2) -> int:
	var code := int(uv.x/16384.)
	if code!=0:
		return (code-1)%10
	return PART[((int(uv.x)>>4)&15) if int(uv.y)%256>=128 else int(uv.x)%16]

func _initialize():
	var errors := 0
	var weighted := 0
	var invalid := 0
	for style in 120:
		var path := "res://shooter/people/humano_%02d_%s.res"%[style%40,["cerca","medio","lejos"][int(style/40)]]
		var mesh := Meshes.assemble(load(path),style)
		var arrays := mesh.surface_get_arrays(0)
		var indices: PackedInt32Array = arrays[12]
		var uv: PackedVector2Array = arrays[5]
		var patch: Dictionary = Meshes.SEAMS.get_meta("mesh_%d"%style)
		for j in patch.count:
			var first := (int(uv[j].x)>>4)&15
			var second := int(uv[j].x)&15
			var weight := int(uv[j].y)%256
			weighted += 1
			if first>=15 or second>=15 or weight<128:
				invalid += 1
			elif weight<255 and first!=second and PARENT[first]!=second and PARENT[second]!=first:
				invalid += 1
		var count := 0
		for j in range(0,indices.size(),3):
			var a := uv[indices[j]]
			var b := uv[indices[j+1]]
			var c := uv[indices[j+2]]
			if owner(a)!=owner(b) or owner(a)!=owner(c):
				if count==0 and errors<3:
					print("mismatch ",style," tri ",j," ",a," ",b," ",c)
				count += 1
		if style%40==0:
			print(style, " vertices ",uv.size()," edits ",patch.changes.size()," caps ",patch.caps.size()," indices ",indices.size()," mismatches ",count)
		errors += count
	print("Skin weights: ",weighted," vertices, ",invalid," invalid")
	print("Segment boundaries: ",errors," errors")
	errors += invalid
	quit(1 if errors else 0)
