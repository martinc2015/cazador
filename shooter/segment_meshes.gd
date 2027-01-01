extends RefCounted
# One cached draw batch per visible profile/LOD. All ten independent indexed
# sections share the same draw call and use the existing pose texture.
const SEAMS := preload("res://shooter/segment_seams.res")
var batches := {}
var counts := {}
var bounds := {}

static func assemble(original: ArrayMesh, style: int) -> ArrayMesh:
	var patch: Dictionary = SEAMS.get_meta("mesh_%d"%style)
	var arrays := original.surface_get_arrays(0)
	assert(arrays[0].size()==patch.count and arrays[12].size()==patch.index_count)
	for k in [0,1,2,4,5,6]:
		if arrays[k]!=null:
			arrays[k].append_array(patch.extra[k])
	var indices: PackedInt32Array = arrays[12]
	var edits: PackedInt32Array = patch.changes
	for j in range(0,edits.size(),2):
		indices[edits[j]] = edits[j+1]
	indices.append_array(patch.caps)
	arrays[12] = indices
	var mesh := ArrayMesh.new()
	var flags := Mesh.ARRAY_CUSTOM_RGB_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT if arrays[6]!=null else 0
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},flags)
	return mesh

func submit(crowd, person: Dictionary, level: int):
	var style: int = person.type+level*crowd.variant_count
	if not batches.has(style):
		var source: MultiMesh = crowd.batches[style]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = assemble(source.mesh,style)
		mm.instance_count = source.instance_count
		mm.visible_instance_count = 0
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = crowd.shared_material if level==0 else crowd.far_material
		node.cast_shadow = crowd.get_child(style).cast_shadow
		crowd.add_child(node)
		batches[style] = mm
	var batch: MultiMesh = batches[style]
	var index: int = counts.get(style,0)
	counts[style] = index+1
	var box: AABB = person.segment_bounds
	bounds[style] = box if index==0 else box.merge(bounds[style])
	var gait: Color = person.gait
	gait.r = -1.-float(person.serial)
	gait.g = -1.-float(person.fall_phase)
	batch.set_instance_custom_data(index,gait)
	batch.set_instance_transform(index,person.rest_pose)

func finish():
	for style in batches:
		var batch: MultiMesh = batches[style]
		var n: int = counts.get(style,0)
		if n>0:
			batch.custom_aabb = bounds[style]
		if batch.visible_instance_count!=n:
			batch.visible_instance_count = n
		counts[style] = 0
