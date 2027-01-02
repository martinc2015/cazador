extends Node3D
# Separate budget for surface contacts. Re-launching a corpse never reuses
# its serial as the key to the previous resting pool.
const BLAST_DENSITY := 2
const LIMIT := [48,88,144,216]
const STREAMS := [20,38,72,112]
const LIFETIME := 145.
var rng := RandomNumberGenerator.new()
var blast
var view: Camera3D
var film := ShaderMaterial.new()
var drops := ShaderMaterial.new()
var mist: ShaderMaterial
var quad := QuadMesh.new()
var bead := SphereMesh.new()
var splashes: Array[ArrayMesh] = []
var marks: Array[MeshInstance3D] = []
var flying: Array[Dictionary] = []
var spare: Array[MeshInstance3D] = []
var elapsed := 0.
var next_dry := 0.
var quality := 2
var settled_count := 0
const TRAIL_LIMIT := [2,3,5,7]
var trails: Array[CPUParticles3D] = []
var following := {}

# A smaller satellite shares the primary trajectory or contact plane.
# Both parts use a single draw, one material and the original collision budget.
func paired(source: PrimitiveMesh,offset: Vector3,factor: float) -> ArrayMesh:
	var arrays := source.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var count := vertices.size()
	for i in count:
		vertices.append(vertices[i]*factor+offset)
		uv.append(Vector2(1.-uv[i].x,uv[i].y))
	for i in indices.size():
		indices.append(indices[i]+count)
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = vertices
	data[Mesh.ARRAY_TEX_UV] = uv
	data[Mesh.ARRAY_INDEX] = indices
	for channel in [Mesh.ARRAY_NORMAL,Mesh.ARRAY_TANGENT]:
		if arrays[channel]!=null:
			data[channel] = arrays[channel]+arrays[channel]
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return mesh

func setup(system, camera: Camera3D):
	blast = system
	view = camera
	var grain := NoiseTexture2D.new()
	grain.width = 256
	grain.height = 256
	grain.seamless = true
	grain.noise = FastNoiseLite.new()
	grain.noise.frequency = .067
	film.shader = preload("res://shooter/blood.gdshader")
	film.set_shader_parameter("grain",grain)
	mist = film.duplicate()
	mist.set_shader_parameter("mist",true)
	drops.shader = preload("res://shooter/drops.gdshader")
	quad.size = Vector2.ONE
	bead.radius = .022
	bead.height = .12
	bead.radial_segments = 7
	bead.rings = 3
	for side in [-1.,1.]:
		splashes.append(paired(quad,Vector3(side*.37,.08,0.),.55))
		splashes.append(paired(quad,Vector3(side*.43,-.13,0.),.72))
	var twins := []
	for side in [-1.,1.]:
		twins.append(paired(bead,Vector3(.087*side,-.056,.037),.68))
		twins.append(paired(bead,Vector3(.048*side,.026,-.102),.53))
	for i in STREAMS.back():
		var item := MeshInstance3D.new()
		item.mesh = twins[i%twins.size()]
		item.material_override = drops
		item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(item)
		item.hide()
		spare.append(item)

	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(.89,.01,.02),Color(.12,.002,.009)])
	for i in TRAIL_LIMIT.back():
		var emitter := CPUParticles3D.new()
		emitter.emitting = false
		emitter.one_shot = true
		emitter.local_coords = false
		emitter.mesh = twins[i%twins.size()]
		emitter.material_override = drops
		emitter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		emitter.particle_flag_align_y = true
		emitter.lifetime_randomness = .36
		emitter.randomness = .42
		emitter.gravity = Vector3.DOWN*9.8
		emitter.damping_min = 1.2
		emitter.damping_max = 3.
		emitter.color_ramp = ramp
		add_child(emitter)
		trails.append(emitter)

# World-space droplets keep flying after the body has moved past them.
# Slot zero is reserved for a direct hit, even in a dense crowd.
func launch_spray(body: RigidBody3D,at: Vector3,direct: bool,normal: Vector3):
	var distance := view.global_position.distance_to(at)
	if distance>(46. if direct else 28.):
		return
	var slot := 0 if direct else 1
	while slot<TRAIL_LIMIT[quality] and trails[slot].emitting:
		slot += 1
	if slot>=TRAIL_LIMIT[quality]:
		return
	var p := trails[slot]
	# Keep the direct spray visible as the fireball clears. Only one
	# emitter gets this density, regardless of how many people are nearby.
	p.amount = [18,26,40,52][quality]*(5 if direct else 1)
	p.lifetime = 1.42 if direct else .96
	p.explosiveness = .56 if direct else .63
	p.scale_amount_min = .78 if direct else .38
	p.scale_amount_max = 2.08 if direct else 1.26
	p.initial_velocity_min = 6.5 if direct else 3.4
	p.initial_velocity_max = 14. if direct else 8.
	p.spread = 68.
	# The first spray rebounds from the entry surface, clear of the fireball.
	var axis := normal if direct else body.linear_velocity.normalized()
	p.direction = (axis+Vector3.UP*.72).normalized()
	p.global_position = at
	p.restart()
	p.emitting = true
	following[slot] = {"source":body,"until":elapsed+p.lifetime*(1.-p.explosiveness)}

func paint(item: MeshInstance3D,kind: String):
	if not item.material_override:
		item.material_override = film.duplicate()
	var mat := item.material_override as ShaderMaterial
	mat.set_shader_parameter("seed",rng.randf()*32.)
	mat.set_shader_parameter("dry",0.)
	mat.set_shader_parameter("runoff",0.)
	mat.set_shader_parameter("porous",.84 if kind in ["soil","road"] else .24)
	item.set_meta("born",elapsed)

func weather(item: MeshInstance3D):
	var age := elapsed-float(item.get_meta("born"))
	var mat := item.material_override as ShaderMaterial
	mat.set_shader_parameter("dry",smoothstep(1.,56.,age))
	if item.get_meta("wall",false):
		mat.set_shader_parameter("runoff",smoothstep(.1,3.,age))
	if age>LIFETIME:
		item.hide()

func stamp(at: Vector3,n: Vector3,size: float,kind: String,pool := false):
	if n.length_squared()<.9 or kind=="body":
		return
	var wall := absf(n.y)<.55
	var up := Vector3.UP.slide(n).normalized() if wall else Vector3.RIGHT.rotated(Vector3.UP,rng.randf()*TAU).slide(n).normalized()
	var basis := Basis(up.cross(n).normalized(),up,n)
	# Sample the footprint against the real scene to reject edges and voids.
	# Resting contacts also occur on furniture, awnings and balconies.
	var mask := preload("res://shooter/ragdoll.gd").WORLD_MASK if pool else 11
	var center: Dictionary = blast.ray(at+n*.09,at-n*.12,mask)
	if center.is_empty() or center.normal.dot(n)<.93:
		return
	at = center.position
	n = center.normal
	basis = Basis(Quaternion(basis.z,n))*basis
	if size>.19:
		for axis in [basis.x,-basis.x,basis.y,-basis.y]:
			var p: Vector3 = at+axis*size*.44
			var result: Dictionary = blast.ray(p+n*.045,p-n*.045,mask)
			if result.is_empty() or result.normal.dot(n)<.97 or absf(n.dot(result.position-p))>.009:
				size *= .32
				break
	# Avoid projecting the satellite past the wall or sidewalk edge.
	var variant := rng.randi_range(0,splashes.size()-1)
	var width := size*rng.randf_range(.76,1.18)
	var reach := .65 if variant%2==0 else .79
	var probe := at+basis.x*width*reach*(-1. if variant<2 else 1.)
	var edge: Dictionary = blast.ray(probe+n*.045,probe-n*.045,mask)
	if edge.is_empty() or edge.normal.dot(n)<.97 or absf(n.dot(edge.position-probe))>.009:
		width *= .5
		variant = (variant+2)%4
	var item: MeshInstance3D
	if marks.size()>=LIMIT[quality]:
		# Keep major contact pools when a shower of tiny droplets lands.
		if size<.38 and marks[0].get_meta("large",false):
			marks.append(marks.pop_front())
			return
		item = marks.pop_front()
		if item.has_meta("growth"):
			(item.get_meta("growth") as Tween).kill()
	else:
		item = MeshInstance3D.new()
		item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(item)
	marks.append(item)
	item.mesh = splashes[variant]
	paint(item,kind)
	item.set_meta("wall",wall)
	item.set_meta("large",pool or size>.85)
	item.global_transform = Transform3D(basis,at+n*rng.randf_range(.003,.006))
	item.show()
	var shape := Vector3(width,size,1.)
	item.scale = shape
	if pool:
		settled_count += 1
		item.scale = shape*.28
		var tween := item.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		item.set_meta("growth",tween)
		tween.tween_property(item,"scale",shape,5.4)

func rest(e: Dictionary,_serial: int):
	stamp(e.at,e.normal,rng.randf_range(1.12,1.85),e.kind,true)

func project(at: Vector3,v: Vector3,direct := false):
	var distance := view.global_position.distance_to(at)
	if distance>46.:
		return
	var count: int = 1 if distance>23. else [2,3,5,7][quality]
	if direct:
		count *= 2
	for i in count:
		if flying.size()>=STREAMS[quality] or spare.is_empty():
			break
		var item: MeshInstance3D = spare.pop_back()
		item.global_position = at
		var impulse := v.limit_length(15.)*rng.randf_range(.19,.52)
		impulse += Vector3(rng.randf_range(-2.,2.),rng.randf_range(.42,2.7),rng.randf_range(-2.,2.))
		var radius := rng.randf_range(.52,1.18) if direct else rng.randf_range(.29,.85)
		flying.append({"mesh":item,"v":impulse,"age":0.,"radius":radius})

func tick(dt: float,gun_marks: Array):
	elapsed += dt
	if not following.is_empty():
		_follow_spray()
	if elapsed>=next_dry:
		next_dry = elapsed+.36
		for mark in marks:
			if mark.visible:
				weather(mark)
		for mark in gun_marks:
			if mark.visible:
				weather(mark)
	for i in range(flying.size()-1,-1,-1):
		var drop := flying[i]
		var obj: MeshInstance3D = drop.mesh
		var start := obj.global_position
		drop.age += dt
		drop.v = (drop.v+Vector3.DOWN*9.8*dt)*exp(-dt*.7)
		var end: Vector3 = start+drop.v*dt
		var hit: Dictionary = blast.ray(start,end)
		if hit or drop.age>1.65:
			if hit:
				stamp(hit.position,hit.normal,.38*drop.radius,"road" if hit.position.y<.08 else "concrete")
			obj.hide()
			spare.append(obj)
			flying.remove_at(i)
			continue
		var speed: float = drop.v.length()
		obj.global_transform = Transform3D(Basis(Quaternion(Vector3.UP,drop.v.normalized())),end)
		obj.scale = Vector3(1.,.42+speed*.19,1.)*drop.radius
		obj.show()

func _follow_spray():
	for i in following.keys():
		var trail: Dictionary = following[i]
		var body: RigidBody3D = trail.source
		var emitter: CPUParticles3D = trails[i]
		if elapsed>=trail.until or not is_instance_valid(body) or body.freeze:
			emitter.emitting = false
			following.erase(i)
		else:
			emitter.global_position = body.global_position
