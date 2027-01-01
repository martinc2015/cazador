extends Node3D

var smoke := ShaderMaterial.new()
var fire: ShaderMaterial
var soot: ShaderMaterial
var blood: ShaderMaterial
var quad := QuadMesh.new()
var light := OmniLight3D.new()
var core := MeshInstance3D.new()
var shock := MeshInstance3D.new()
var layers: Array[Array] = []
var muzzle: CPUParticles3D
var trail: CPUParticles3D
var marks: Array[MeshInstance3D] = []
var rubble: Array[RigidBody3D] = []
var cursor := 0
var chip := 0
var age := 10.
var quality := 2
var budget := 2
var origin: Vector3
var sounds: Array[AudioStreamPlayer3D] = []


func emitter(mat: Material,life: float,speed: float,size: float,gravity: float,spread: float,continuous := false) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.one_shot = not continuous
	p.local_coords = false
	p.explosiveness = 0. if continuous else .92
	p.randomness = .28
	p.lifetime = life
	p.spread = spread
	p.direction = Vector3.UP
	p.gravity = Vector3.UP*gravity
	p.initial_velocity_min = speed*.27
	p.initial_velocity_max = speed
	p.scale_amount_min = size*.46
	p.scale_amount_max = size
	p.scale_amount_curve = Curve.new()
	p.scale_amount_curve.add_point(Vector2(0,.18))
	p.scale_amount_curve.add_point(Vector2(.24,.78))
	p.scale_amount_curve.add_point(Vector2(1,1))
	p.color_ramp = Gradient.new()
	p.color_ramp.offsets = PackedFloat32Array([0.,.26,1.])
	p.color_ramp.colors = PackedColorArray([Color(.38,.35,.33,.96),Color(.83,.8,.78,.92),Color(1,1,1,0)])
	p.mesh = quad
	p.material_override = mat
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p

func setup(player):
	for kind in ["road","concrete","wall","soil","prop","body","drag"]:
		var bank := []
		for i in 3:
			bank.append(load("res://assets/audio/fall_%s_%d.wav"%[kind,i]))
		takes[kind] = bank
	var noise := NoiseTexture2D.new()
	noise.width = 256
	noise.height = 256
	noise.seamless = true
	noise.noise = FastNoiseLite.new()
	noise.noise.frequency = .039
	smoke.shader = preload("res://shooter/plume.gdshader")
	smoke.set_shader_parameter("turbulence",noise)
	fire = smoke.duplicate()
	fire.set_shader_parameter("flame",true)
	soot = smoke.duplicate()
	soot.set_shader_parameter("stain",true)
	blood = soot.duplicate()
	blood.set_shader_parameter("blood",true)
	quad.size = Vector2.ONE
	var vapor := smoke.duplicate() as ShaderMaterial
	vapor.set_shader_parameter("vapor",true)
	muzzle = emitter(vapor,.61,1.8,.6,1.,52.)
	muzzle.amount = 13
	trail = emitter(vapor,1.32,.51,.61,.54,130.,true)
	trail.amount = 93
	add_child(light)
	light.light_color = Color("#ffab54")
	light.hide()
	core.mesh = SphereMesh.new()
	core.mesh.radial_segments = 32
	core.mesh.rings = 18
	core.material_override = ShaderMaterial.new()
	core.material_override.shader = preload("res://shooter/core.gdshader")
	core.material_override.set_shader_parameter("turbulence",noise)
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(core)
	core.hide()
	shock.mesh = quad
	shock.material_override = ShaderMaterial.new()
	shock.material_override.shader = preload("res://shooter/pressure.gdshader")
	shock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shock)
	shock.hide()
	var spark := StandardMaterial3D.new()
	spark.vertex_color_use_as_albedo = true
	spark.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	spark.emission_enabled = true
	spark.emission = Color("#ff630a")
	spark.emission_energy_multiplier = 4.
	for i in 7:
		var dust := emitter(vapor,1.72,9.,2.25,-.4,180.)
		dust.particle_flag_disable_z = false
		dust.particle_flag_align_y = false
		dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		dust.emission_ring_axis = Vector3.UP
		dust.emission_ring_height = .18
		dust.emission_ring_radius = 2.
		dust.emission_ring_inner_radius = .6
		dust.direction = Vector3.UP
		dust.spread = 12.
		dust.initial_velocity_max = 1.1
		dust.initial_velocity_min = .3
		dust.radial_accel_min = 4.
		dust.radial_accel_max = 10.
		dust.gravity = Vector3(0,.42,0)
		var sparks := emitter(spark,1.8,15.,1.,-9.,88.)
		sparks.mesh = BoxMesh.new()
		sparks.mesh.size = Vector3(.024,.15,.024)
		sparks.particle_flag_align_y = true
		var tongues := emitter(fire,.83,6.2,3.8,2.4,125.)
		var column := emitter(smoke,6.6,2.9,5.1,.27,63.)
		var embers := emitter(fire,3.4,.64,.74,.13,85.)
		embers.explosiveness = .22
		layers.append([tongues,column,dust,sparks,embers])
	for i in 100:
		var m := MeshInstance3D.new()
		m.mesh = quad
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		m.hide()
		marks.append(m)
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color("#493f36")
	stone.roughness = 1.
	for i in 84:
		var b := RigidBody3D.new()
		b.collision_layer = 0
		b.collision_mask = 11
		b.freeze = true
		b.physics_material_override = PhysicsMaterial.new()
		b.physics_material_override.bounce = .27
		var mesh := MeshInstance3D.new()
		mesh.mesh = BoxMesh.new()
		mesh.mesh.size = Vector3(1,.61,.82)*randf_range(.04,.19)
		mesh.material_override = stone
		b.add_child(mesh)
		var c := CollisionShape3D.new()
		c.shape = BoxShape3D.new()
		c.shape.size = mesh.mesh.size
		b.add_child(c)
		add_child(b)
		b.add_collision_exception_with(player)
		b.hide()
		rubble.append(b)
	for i in 12:
		var s := AudioStreamPlayer3D.new()
		s.max_distance = 90
		s.unit_size = 6
		add_child(s)
		sounds.append(s)

var foley_rng := RandomNumberGenerator.new()
var previous := {}
var sound_count := 0
var frame := -1
var used := 0
var takes := {}
func play_contact(e: Dictionary):
	if frame!=Engine.get_physics_frames():
		frame = Engine.get_physics_frames()
		used = 0
	if used>=4:
		return
	var s: AudioStreamPlayer3D
	var active := 0
	for channel in sounds:
		if channel.playing:
			active += 1
		elif not s:
			s = channel
	if not s:
		return
	var index := (int(previous.get(e.kind,0))+foley_rng.randi_range(1,2))%3
	previous[e.kind] = index
	var pitch := .87 if e.part==0 else (1.12 if e.part==1 else 1.29)
	var level := clampf(4.4*log(maxf(.01,e.energy/320.)),-17.,5.)
	if e.kind=="drag":
		level -= 6.
		pitch = 1.
	s.global_position = e.at
	s.stream = takes[e.kind][index]
	s.pitch_scale = pitch*foley_rng.randf_range(.93,1.06)
	s.volume_db = -12.+level+minf(e.get("height",0.)*.45,2.)-active*.68+foley_rng.randf_range(-1.,1.)-maxf(0.,1.-age*2.)*4.
	s.play()
	used += 1
	sound_count += 1

func mark(at: Vector3,normal: Vector3,size: float,red := false):
	if normal.length_squared()<.5:
		return
	var m := marks[cursor]
	cursor = (cursor+1)%[18,36,68,100][quality]
	m.material_override = blood if red else soot
	m.global_transform = Transform3D(Basis(Quaternion(Vector3.BACK,normal))*Basis(Vector3.BACK,randf()*TAU),at+normal*randf_range(.007,.017))
	m.scale = Vector3(size,size*randf_range(.69,1.14),1)
	m.show()

func erupt(at: Vector3,n: Vector3,distance: float):
	origin = at+n*.23
	age = 0.
	budget = maxi(0,quality-int(distance/36.))
	var batch := layers[cursor_layer]
	cursor_layer = (cursor_layer+1)%layers.size()
	var counts := [22,30,27,124,16]
	for i in batch.size():
		var p: CPUParticles3D = batch[i]
		p.global_position = origin
		p.amount = maxi(3,int(counts[i]*[.27,.57,1.,1.6][budget]))
		if i==0:
			p.direction = (Vector3.UP+n*.72+Vector3(randf_range(-.5,.5),0,randf_range(-.5,.5))).normalized()
		p.restart()
		p.emitting = true
	light.global_position = origin+n*.54
	light.omni_range = 16.
	light.visible = budget>0
	core.global_position = origin
	core.rotation.y = randf()*TAU
	core.show()
	shock.global_position = origin
	shock.visible = budget>=2 and distance>3.
	for i in [5,11,19,28][budget]:
		var b := rubble[chip]
		chip = (chip+1)%rubble.size()
		var dir := (Vector3(randf_range(-1.,1.),randf_range(.16,1.),randf_range(-1.,1.))+n*.42).normalized()
		b.global_position = origin+dir*.14
		b.freeze = false
		b.sleeping = false
		b.linear_velocity = dir*randf_range(3.,12.)
		b.angular_velocity = dir.cross(Vector3.UP)*18.
		b.show()
	advance(0.)

var cursor_layer := 0

func advance(dt: float):
	age += dt
	if age-dt>.65:
		return
	light.light_energy = 14.*exp(-age*8.)+1.8*exp(-age*3.)*(1.+.33*sin(age*61.))
	light.light_color = Color("#fff3bf").lerp(Color("#ff6720"),smoothstep(.02,.16,age))
	light.visible = budget>0 and age<.63
	if core.visible:
		core.material_override.set_shader_parameter("age",age)
		var radius := 1.1+3.6*(1.-exp(-age*14.))
		core.scale = Vector3(radius,radius*(.64+age),radius*.86)
		core.visible = age<.51
	shock.scale = Vector3.ONE*(.2+age*39.)
	if age>.32:
		shock.hide()
