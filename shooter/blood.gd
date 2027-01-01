extends Node3D
# Separate budget for surface contacts. Re-launching a corpse never reuses
# its serial as the key to the previous resting pool.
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
var marks: Array[MeshInstance3D] = []
var flying: Array[Dictionary] = []
var spare: Array[MeshInstance3D] = []
var elapsed := 0.
var next_dry := 0.
var quality := 2
var settled_count := 0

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
	for i in STREAMS.back():
		var item := MeshInstance3D.new()
		item.mesh = bead
		item.material_override = drops
		item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(item)
		item.hide()
		spare.append(item)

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
	var center: Dictionary = blast.ray(at+n*.09,at-n*.12)
	if center.is_empty() or center.normal.dot(n)<.93:
		return
	at = center.position
	n = center.normal
	basis = Basis(Quaternion(basis.z,n))*basis
	if size>.19:
		for axis in [basis.x,-basis.x,basis.y,-basis.y]:
			var p: Vector3 = at+axis*size*.44
			var result: Dictionary = blast.ray(p+n*.045,p-n*.045)
			if result.is_empty() or result.normal.dot(n)<.97 or absf(n.dot(result.position-p))>.009:
				size *= .32
				break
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
		item.mesh = quad
		item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(item)
	marks.append(item)
	paint(item,kind)
	item.set_meta("wall",wall)
	item.set_meta("large",pool or size>.85)
	item.global_transform = Transform3D(basis,at+n*rng.randf_range(.003,.006))
	item.show()
	var shape := Vector3(size*rng.randf_range(.76,1.18),size,1.)
	item.scale = shape
	if pool:
		settled_count += 1
		item.scale = shape*.28
		var tween := item.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		item.set_meta("growth",tween)
		tween.tween_property(item,"scale",shape,5.4)

func rest(e: Dictionary,_serial: int):
	stamp(e.at,e.normal,rng.randf_range(1.12,1.85),e.kind,true)

func project(at: Vector3,v: Vector3):
	var distance := view.global_position.distance_to(at)
	if distance>46.:
		return
	var count: int = 1 if distance>23. else [2,3,5,7][quality]
	for i in count:
		if flying.size()>=STREAMS[quality] or spare.is_empty():
			break
		var item: MeshInstance3D = spare.pop_back()
		item.global_position = at
		var impulse := v.limit_length(15.)*rng.randf_range(.19,.52)
		impulse += Vector3(rng.randf_range(-2.,2.),rng.randf_range(.42,2.7),rng.randf_range(-2.,2.))
		flying.append({"mesh":item,"v":impulse,"age":0.,"radius":rng.randf_range(.29,.85)})

func tick(dt: float,gun_marks: Array):
	elapsed += dt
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
