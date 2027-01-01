extends Node3D

const SOUNDS := {
	"pin":[preload("res://assets/audio/glass_pin.wav"),preload("res://assets/audio/glass_pin_b.wav")],
	"crack":[preload("res://assets/audio/glass_crack.wav"),preload("res://assets/audio/glass_crack_b.wav")],
	"partial":[preload("res://assets/audio/glass_partial.wav"),preload("res://assets/audio/glass_partial_b.wav")],
	"collapse":[preload("res://assets/audio/glass_collapse.wav"),preload("res://assets/audio/glass_collapse_b.wav")],
	"cascade":[preload("res://assets/audio/glass_cascade.wav"),preload("res://assets/audio/glass_cascade_b.wav")],
	"skip":[preload("res://assets/audio/glass_skip.wav"),preload("res://assets/audio/glass_skip_b.wav")],
	"slide":[preload("res://assets/audio/glass_slide.wav"),preload("res://assets/audio/glass_slide_b.wav")]
}
const LIMIT := [18,40,76,124]
const WEB_LIMIT := [8,18,32,50]
const LIFE := [6.,13.,24.,44.]
var quality := 1
var random := RandomNumberGenerator.new()
var patterns := []
var active := []
var pool := []
var emitters := []
var voices: Array[AudioStreamPlayer3D] = []
var takes := {}
var surface := StandardMaterial3D.new()
var contact := PhysicsMaterial.new()
var quota := 0
var period := -1
var landings := 0

# Intersect the cell with the half-plane nearer to its own seed.
func clip(poly: PackedVector2Array, mid: Vector2, axis: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	var prev := poly[-1]
	var d := (prev-mid).dot(axis)
	for point in poly:
		var next := (point-mid).dot(axis)
		if (next<=0.)!=(d<=0.):
			out.append(prev.lerp(point,d/(d-next)))
		if next<=0.:
			out.append(point)
		prev = point
		d = next
	return out

func prepare():
	set_physics_process(false)
	contact.friction = .68
	contact.bounce = .19
	surface.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	surface.vertex_color_use_as_albedo = true
	surface.roughness = .115
	surface.metallic_specular = .65
	surface.cull_mode = BaseMaterial3D.CULL_DISABLED
	random.seed = 6951
	# Voronoi patterns shared by every impact. Build convex extrusions once.
	for group in 3:
		var seeds := PackedVector2Array()
		for j in 4:
			for i in 5:
				seeds.append(Vector2(i+random.randf_range(.08,.92),j+random.randf_range(.08,.92)))
		var pieces := []
		for seed_point in seeds:
			var cell := PackedVector2Array([Vector2.ZERO,Vector2(5,0),Vector2(5,4),Vector2(0,4)])
			for other in seeds:
				if other!=seed_point:
					cell = clip(cell,(other+seed_point)*.5,other-seed_point)
			pieces.append(build_piece(cell,[.054,.115,.185][group]))
		patterns.append(pieces)
	random.randomize()

func build_piece(poly: PackedVector2Array,scale_factor: float) -> Dictionary:
	var center := Vector2.ZERO
	for point in poly:
		center += point
	center /= poly.size()
	var vertices := PackedVector3Array()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var area := 0.
	var n := poly.size()
	for sign_z in [-1.,1.]:
		for i in n:
			var p := (poly[i]-center)*scale_factor
			vertices.append(Vector3(p.x,p.y,.004*sign_z))
	for i in n:
		var j := (i+1)%n
		area += vertices[i].cross(vertices[j]).length()*.5
		st.set_color(Color(.32,.76,.64,.85))
		for k in [i,j,j+n,i,j+n,i+n]:
			st.add_vertex(vertices[k])
		if i>0 and i<n-1:
			st.set_color(Color(.66,.89,.94,.39))
			for k in [0,i+1,i,n,i+n,i+1+n]:
				st.add_vertex(vertices[k])
	st.generate_normals()
	var hull := ConvexPolygonShape3D.new()
	hull.margin = .001
	hull.points = vertices
	return {"shape":hull,"mesh":st.commit(),"mass":maxf(.014,area*15.)}

func voice(kind: String,at: Vector3,db: float):
	var tick := Engine.get_physics_frames()
	if period!=tick:
		period = tick
		quota = 0
	if quota>=3 and kind!="cascade":
		return
	var v: AudioStreamPlayer3D
	for candidate in voices:
		if not candidate.playing:
			v = candidate
			break
	if not v:
		if voices.size()>=8:
			if kind!="cascade":
				return
			v = voices[0]
		else:
			v = AudioStreamPlayer3D.new()
			v.unit_size = 5.
			v.max_distance = 52.
			v.max_db = -7.
			add_child(v)
			voices.append(v)
	v.global_position = at
	takes[kind] = 1-int(takes.get(kind,random.randi()%2))
	v.stream = SOUNDS[kind][takes[kind]]
	v.volume_db = db+random.randf_range(-1.,1.)
	v.pitch_scale = random.randf_range(.88,1.14)
	v.play()
	quota += 1

func cascade(at: Vector3,count: int):
	voice("cascade",at,clampf(-17.+count*.42,-17.,-9.))

func acquire() -> Dictionary:
	if not pool.is_empty():
		return pool.pop_back()
	var body := RigidBody3D.new()
	body.collision_layer = 0
	body.collision_mask = 11|16|32
	body.continuous_cd = true
	body.max_contacts_reported = 1
	body.angular_damp = 1.5
	body.physics_material_override = contact
	var geometry := MeshInstance3D.new()
	geometry.material_override = surface
	geometry.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(geometry)
	var col := CollisionShape3D.new()
	body.add_child(col)
	add_child(body)
	return {"body":body,"visual":geometry,"col":col}

func dust(at: Vector3,normal: Vector3,stage: int):
	var puff: GPUParticles3D
	for e in emitters:
		if not e.emitting:
			puff = e
			break
	if not puff:
		if emitters.size()>=[2,4,7,10][quality]:
			return
		puff = GPUParticles3D.new()
		puff.emitting = false
		puff.one_shot = true
		puff.explosiveness = .95
		puff.lifetime = .52
		puff.amount = 42
		puff.visibility_aabb = AABB(Vector3(-4,-5,-4),Vector3(8,10,8))
		puff.draw_pass_1 = patterns[0][3].mesh
		puff.material_override = surface
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := ParticleProcessMaterial.new()
		mat.spread = 74.
		mat.initial_velocity_min = 1.
		mat.initial_velocity_max = 6.
		mat.angular_velocity_min = -750.
		mat.angular_velocity_max = 750.
		mat.scale_min = .13
		mat.scale_max = .64
		mat.gravity = Vector3.DOWN*10.
		mat.lifetime_randomness = .48
		puff.process_material = mat
		add_child(puff)
		emitters.append(puff)
	puff.global_position = at
	puff.process_material.direction = normal
	puff.amount_ratio = minf(1.,(.12+.09*quality)*stage)
	puff.restart()
	puff.emitting = true

func burst(t: Transform3D,uv: Vector2,stage: int,blast: bool,pressure := Vector3.ZERO):
	var at := t*Vector3(uv.x-.5,uv.y-.5,0.)
	var cam := get_viewport().get_camera_3d()
	var dist := at.distance_to(cam.global_position) if cam else 0.
	if dist>54.:
		return
	voice(["","pin","partial","collapse"][stage],at,-14. if blast else -9.)
	if stage==1 and not blast:
		voice("crack",at,-13.)
	if dist>[13.,20.,32.,44.][quality]:
		return
	dust(at,t.basis.z,stage)
	var limit: int = (WEB_LIMIT if OS.has_feature("web") else LIMIT)[quality]
	var count := mini(limit,[0,2,5,10][stage]+quality)
	if dist>16.:
		count = maxi(1,count/3)
	for i in count:
		if active.size()>=limit:
			var oldest: Dictionary = active[0]
			if oldest.age<2. or not oldest.body.sleeping:
				break
			recycle(0)
		var set_index := random.randi_range(0,stage-1)
		var piece: Dictionary = patterns[set_index][random.randi_range(0,19)]
		var item := acquire()
		var b: RigidBody3D = item.body
		item.visual.mesh = piece.mesh
		item.col.shape = piece.shape
		b.mass = piece.mass
		var pos := at
		if stage==3:
			pos = t*Vector3(random.randf_range(-.41,.41),random.randf_range(-.41,.41),0.)
		var n := t.basis.z
		b.global_transform = Transform3D(t.basis.orthonormalized().rotated(n,random.randf()*TAU),pos+n*.079)
		b.freeze = false
		b.sleeping = false
		b.show()
		var out := n*random.randf_range(.65,2.7)+Vector3.UP*random.randf_range(-.9,1.5)
		out += t.basis.x.normalized()*random.randf_range(-1.6,1.6)
		b.linear_velocity = out*(1.83 if blast else 1.)+pressure*3.
		b.angular_velocity = random.randfn(12.,3.)*Vector3(random.randf(),random.randf(),random.randf()).normalized()
		item.age = 0.
		item.speed = 0.
		item.hit = false
		item.still = 0.
		item.scraped = false
		active.append(item)
	set_physics_process(not active.is_empty())

func _exit_tree():
	for v in voices:
		v.stop()
		v.stream = null

func recycle(i: int):
	var item: Dictionary = active[i]
	item.body.freeze = true
	item.body.hide()
	item.col.shape = null
	pool.append(item)
	active.remove_at(i)

func _physics_process(dt):
	for i in range(active.size()-1,-1,-1):
		var item: Dictionary = active[i]
		var b: RigidBody3D = item.body
		item.age += dt
		if (item.age>LIFE[quality] and b.sleeping) or b.position.y<-.3 or item.age>60.:
			recycle(i)
			continue
		if b.sleeping:
			continue
		# Resolve interpenetration kicks from very thin hulls caught in trim.
		if b.linear_velocity.y>6.:
			b.linear_velocity.y = 4.
		var speed := b.linear_velocity.length()
		if b.get_contact_count()>0:
			if speed<.27:
				item.still += dt
				if item.still>.18:
					b.linear_velocity = Vector3.ZERO
					b.angular_velocity = Vector3.ZERO
					b.sleeping = true
					continue
			else:
				item.still = 0.
			if not item.hit and item.speed>1.35:
				item.hit = true
				landings += 1
				voice("skip",b.global_position,clampf(-28.+item.speed,-26.,-14.))
			elif item.hit and speed>.4 and speed<2. and not item.scraped:
				voice("slide",b.global_position,-25.)
				item.scraped = true
		item.speed = speed
	if active.is_empty():
		set_physics_process(false)
