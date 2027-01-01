extends SceneTree
# Offline only. Keep the original meshes, atlas, UVs and walk animation intact.
# Each patch contains only new boundary vertices and replacement indices.
const PART := [0,0,1,4,5,5,2,3,3,8,9,9,6,7,7]
var source: Array
var extra: Array
var copies := {}
var changes := PackedInt32Array()
var triangles := PackedInt32Array()

func vertex(id: int, code: int) -> int:
	var key := Vector2i(id,code)
	if copies.has(key):
		return copies[key]
	var index: int = source[0].size()+extra[0].size()
	copies[key] = index
	extra[0].append(source[0][id])
	extra[1].append(source[1][id])
	extra[4].append(source[4][id])
	extra[5].append(source[5][id]+Vector2(code*16384,0))
	for k in 4:
		extra[2].append(source[2][id*4+k])
	if source[6]!=null:
		for k in 3:
			extra[6].append(source[6][id*3+k])
	return index

func bake(mesh: ArrayMesh) -> Dictionary:
	source = mesh.surface_get_arrays(0)
	extra = [PackedVector3Array(),PackedVector3Array(),PackedFloat32Array(),null,PackedVector2Array(),PackedVector2Array(),PackedFloat32Array()]
	copies.clear()
	changes = PackedInt32Array()
	triangles = PackedInt32Array()
	var points: PackedVector3Array = source[0]
	var indices: PackedInt32Array = source[12]
	var parts := PackedInt32Array()
	var weld := PackedInt32Array()
	var coincident := {}
	for i in points.size():
		var uv: Vector2 = source[5][i]
		var bone := ((int(uv.x)>>4)&15) if int(uv.y)%256>=128 else int(uv.x)%16
		parts.append(PART[bone])
		var key := Vector3i((points[i]*100000.).round())
		if not coincident.has(key):
			coincident[key] = i
		weld.append(coincident[key])
	var edges := {}
	var seams := {}
	var owners := {}
	for start in range(0,indices.size(),3):
		var a := parts[indices[start]]
		var b := parts[indices[start+1]]
		var c := parts[indices[start+2]]
		var owner := b if b==c else a
		owners[owner] = true
		for j in 3:
			var i := indices[start+j]
			var next := indices[start+(j+1)%3]
			if parts[i]!=owner:
				changes.append(start+j)
				changes.append(vertex(i,1+owner))
			var key := Vector2i(mini(weld[i],weld[next]),maxi(weld[i],weld[next]))
			if not edges.has(key):
				edges[key] = Vector3i(owner,i,next)
				continue
			var prev: Vector3i = edges[key]
			edges.erase(key)
			if prev.x==owner:
				continue
			for side in [Vector4i(owner,prev.x,i,next),Vector4i(prev.x,owner,prev.y,prev.z)]:
				var code: int = 11+side.x+side.y*10
				if not seams.has(code):
					seams[code] = PackedInt32Array()
				seams[code].append(side.z)
				seams[code].append(side.w)
	assert(owners.size()==10)
	# Each side has a fan sharing its own segment's correction transform.
	for code in seams:
		var loop: PackedInt32Array = seams[code]
		var center := Vector3.ZERO
		for i in loop:
			center += points[i]
		center /= loop.size()
		var hub := vertex(loop[0],code+100)
		extra[0][hub-points.size()] = center
		for j in range(0,loop.size(),2):
			triangles.append(hub)
			triangles.append(vertex(loop[j],code))
			triangles.append(vertex(loop[j+1],code))
	return {"count":points.size(),"index_count":indices.size(),"extra":extra,"changes":changes,"caps":triangles}

func _initialize():
	var catalog := Resource.new()
	for level in 3:
		for style in 40:
			var path := "res://shooter/people/humano_%02d_%s.res"%[style,["cerca","medio","lejos"][level]]
			catalog.set_meta("mesh_%d"%(level*40+style),bake(load(path)))
	var result := ResourceSaver.save(catalog,"res://shooter/segment_seams.res",ResourceSaver.FLAG_COMPRESS)
	print("Seam patches ",catalog.get_meta_list().size()," status ",result)
	quit(result)
