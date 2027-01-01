extends Node3D
var prop := Node3D.new()
var prop_mat := StandardMaterial3D.new()
var charge_shell := Node3D.new()
var rocket := Node3D.new()
var exhaust: MeshInstance3D
var jet := AudioStreamPlayer3D.new()
var fx := preload("res://shooter/detonation.gd").new()
var blast
var active := false
var charge := 0.
var charge_duration := 1.15
var direction: Vector3
var converge := 0.
var distance := 0.
var camera: Camera3D
var kick := 0.
var spring := 0.
var step := 0.
var shake_time := 0.
var trauma := 0.
var side := 0.
var glare := 0.
var music: AudioStreamPlayer
var music_db := 0.
var flash: MeshInstance3D
var muzzle_light := OmniLight3D.new()
signal burst_finished(at: Vector3)

func setup(view: Camera3D,world: Node3D,owner_action) -> void:
	camera = view
	blast = preload("res://shooter/blast.gd").new(owner_action)
	world.add_child(fx)
	fx.setup(owner_action.player)
	music = world.get_node_or_null("../../Musica")
	if music:
		music_db = music.volume_db
	camera.add_child(self)
	position = Vector3(.265,-.26,-.50)
	prop_mat.albedo_color = Color("#4b504b")
	prop_mat.roughness = .63
	prop_mat.metallic = .32
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("#23282b")
	dark.roughness = .8
	var accent := StandardMaterial3D.new()
	accent.albedo_color = Color("#85705a")
	accent.roughness = .66
	add_child(prop)
	# Complete decorative silhouette: solid stylized housing, panels
	# and grip. These meshes are visual only, not a replica or mechanism.
	_piece(Vector3(0,0,-.11),.084,.63,prop_mat)
	_piece(Vector3(0,0,-.41),.104,.12,dark)
	_piece(Vector3(0,0,.18),.093,.11,dark)
	_piece(Vector3(0,0,-.25),.089,.026,accent)
	_piece(Vector3(0,0,.03),.089,.028,accent)
	_box(Vector3(0,-.079,-.03),Vector3(.13,.065,.36),dark)
	_box(Vector3(0,-.143,.06),Vector3(.075,.145,.095),dark).rotation.x = -.18
	_box(Vector3(0,-.115,-.25),Vector3(.086,.072,.14),prop_mat)
	for side in [-1.,1.]:
		_box(Vector3(side*.081,-.016,-.07),Vector3(.025,.09,.22),dark)
		_box(Vector3(side*.096,-.016,-.07),Vector3(.012,.042,.16),accent)
	prop.add_child(charge_shell)
	charge_shell.position.z = .075
	var sleeve := CylinderMesh.new()
	sleeve.top_radius = .09
	sleeve.bottom_radius = .09
	sleeve.height = .12
	sleeve.radial_segments = 16
	var sleeve_mesh := _mesh(charge_shell,sleeve,dark)
	sleeve_mesh.rotation.x = PI*.5
	world.add_child(rocket)
	var olive := StandardMaterial3D.new()
	olive.albedo_color = Color("#868351")
	olive.roughness = .68
	for section in [[.082,.082,.53,0.,olive],[.008,.089,.24,-.385,dark],[.084,.084,.036,-.22,accent],[.062,.077,.19,.35,dark]]:
		var mesh := CylinderMesh.new()
		mesh.top_radius = section[0]
		mesh.bottom_radius = section[1]
		mesh.height = section[2]
		var item := _mesh(rocket,mesh,section[4])
		item.rotation.x = -PI*.5
		item.position.z = section[3]
	for i in 4:
		var fin := BoxMesh.new()
		fin.size = Vector3(.012,.13,.21)
		var f := _mesh(rocket,fin,olive)
		f.rotation.z = PI*.5*i
		f.position = f.basis.y*.104+Vector3.BACK*.31
	var cone := CylinderMesh.new()
	cone.top_radius = .031
	cone.bottom_radius = .004
	cone.height = .39
	exhaust = _mesh(rocket,cone,_luminous(Color(.98,.31,.035)))
	exhaust.rotation.x = -PI*.5
	exhaust.position.z = .62
	rocket.add_child(jet)
	jet.stream = preload("res://assets/audio/jet.wav")
	jet.volume_db = -11
	jet.unit_size = 7.
	rocket.hide()
	flash = _mesh(prop,fx.quad,fx.fire)
	flash.position.z = -.62
	prop.add_child(muzzle_light)
	muzzle_light.position.z = -.55
	muzzle_light.light_color = Color("#ffd89c")
	muzzle_light.omni_range = 5.
	muzzle_light.hide()
	hide()

func _mesh(parent: Node3D, geometry: Mesh, mat: Material) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = geometry
	item.material_override = mat
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(item)
	return item

func _luminous(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 1.5
	return mat

func _box(at: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var item := _mesh(prop,mesh,mat)
	item.position = at
	return item

func _piece(at: Vector3, radius: float, length: float, mat: Material) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = length
	mesh.radial_segments = 16
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.rotation.x = PI*.5
	piece.position = at
	piece.material_override = mat
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	prop.add_child(piece)

func set_detail(level: int):
	fx.quality = clampi(level,0,3)

func launch():
	active = true
	charge = charge_duration
	spring = 6.4
	shake_time = 0.
	trauma = maxf(.69,trauma)
	side = randf_range(-.42,.42)
	direction = -camera.global_basis.z
	distance = 0.
	var eye := camera.global_position
	var mouth := muzzle_light.global_position
	blast.prepare(eye,direction)
	var close_hit: Dictionary = blast.trace(eye,eye+direction*6.)
	var target: Vector3 = close_hit.get("position",eye+direction*6.)
	var blocked: Dictionary = blast.trace(eye,mouth)
	if blocked or eye.distance_to(target)<1.15:
		mouth = eye
	converge = mouth.distance_to(target)
	direction = mouth.direction_to(target)
	rocket.global_position = mouth
	if direction.length_squared()>.9:
		rocket.look_at(mouth+direction)
	else:
		direction = -camera.global_basis.z
		converge = 0.
		rocket.global_basis = camera.global_basis
	rocket.show()
	jet.play()
	flash.show()
	flash.scale = Vector3.ONE*.5
	muzzle_light.visible = fx.quality>0
	muzzle_light.light_energy = 7.
	fx.muzzle.global_position = muzzle_light.global_position
	fx.muzzle.direction = direction
	fx.muzzle.restart()
	fx.muzzle.emitting = true
	fx.trail.global_position = fx.muzzle.global_position
	fx.trail.emitting = true
	_fly(.94 if mouth==eye else .23)

func _fly(length: float):
	if converge>0. and distance<converge and distance+length>=converge:
		var before := converge-distance
		converge = 0.
		_fly(before+.002)
		if not active:
			return
		direction = blast.axis
		rocket.look_at(rocket.global_position+direction)
		length -= before
		if length<=.002:
			return
	var a := rocket.global_position
	var b := a+direction*length
	var hit: Dictionary = blast.trace(a,b)
	distance += length
	if hit.is_empty() and distance<145.:
		rocket.global_position = b
		exhaust.scale.y = randf_range(.68,1.23)
		fx.trail.global_position = b-direction*.52
		jet.pitch_scale = .86+distance*.004
		return
	active = false
	jet.stop()
	rocket.hide()
	fx.trail.emitting = false
	var at: Vector3 = hit.get("position",b)
	var normal: Vector3 = hit.get("normal",-direction)
	var eye := camera.global_position
	var d := eye.distance_to(at)
	var pressure := (1.-smoothstep(1.,32.,d))*(1. if blast.ray(at+normal*.05,eye).is_empty() else .28)
	shake_time = 0.
	trauma = maxf(trauma,pressure)
	side = camera.global_basis.x.dot(eye.direction_to(at))
	glare = pressure*.26
	fx.erupt(at,normal,d)
	blast.action.windows.wave(at,normal,hit)
	if hit and not hit.has("npc") and not hit.has("pane"):
		fx.mark(at,normal,randf_range(4.,6.))
	if normal.y<.8:
		var ground: Dictionary = blast.ray(at+normal*.18,at+normal*.18+Vector3.DOWN*4.)
		if ground:
			fx.mark(ground.position,ground.normal,3.6)
	blast.detonate(at,normal,hit.get("npc",{}),hit.get("part",0))
	burst_finished.emit(at)

func advance(dt: float):
	blast.update(dt)
	fx.advance(dt)
	if active:
		_fly(dt*49.)
	charge = maxf(0.,charge-dt)
	var elapsed := charge_duration-charge
	flash.visible = elapsed<.058
	flash.scale = Vector3.ONE*(.48+randf()*.14) if flash.visible else Vector3.ONE
	muzzle_light.visible = elapsed<.066 and fx.quality>0
	muzzle_light.light_energy = 7.*exp(-elapsed*47.)
	var h := minf(.033,dt)
	spring -= (kick*208.+spring*23.)*h
	kick += spring*h
	var speed: float = minf(1.,blast.action.player.velocity.length()*.22)
	step += dt*(6.+speed*3.)
	var reload := smoothstep(.15,.57,elapsed)*(1.-smoothstep(.72,charge_duration,elapsed))
	prop.position = Vector3(.018*sin(step)*speed,.28*kick-.14*reload+.012*sin(step*2.)*speed,kick*.68)
	prop.rotation = Vector3(kick*.93-.31*reload,.13*reload,-.48*reload+.015*sin(step)*speed)
	charge_shell.position.z = .075-.14*reload
	charge_shell.rotation.y = reload*2.4
	trauma *= exp(-dt*7.4)
	glare = maxf(0.,glare-dt*2.7)
	shake_time += dt
	camera.rotation = Vector3(.022*sin(shake_time*91.)+.025*sin(shake_time*26.),.013*cos(shake_time*77.)+.013*side,.014*sin(shake_time*37.))*trauma
	if music and trauma>.001:
		music.volume_db = music_db-10.*trauma
	elif music and music.volume_db != music_db:
		music.volume_db = music_db

func reset():
	active = false
	rocket.hide()
	flash.hide()
	jet.stop()
	charge = 0.
	trauma = 0.
	glare = 0.
	camera.rotation = Vector3.ZERO
	if music:
		music.volume_db = music_db
	fx.trail.emitting = false
	fx.age = 10.
	fx.light.hide()
	fx.core.hide()
	fx.shock.hide()
	for s in fx.sounds:
		s.stop()
