extends Node3D
## Fictional arcade prop and purely visual pulse. No ballistic simulation.
var prop := Node3D.new()
var orb: MeshInstance3D
var wave: MeshInstance3D
var sparks: CPUParticles3D
var glow_mat := StandardMaterial3D.new()
var prop_mat := StandardMaterial3D.new()
var wave_mat := StandardMaterial3D.new()
var charge_shell := Node3D.new()
var flash_core: MeshInstance3D
var cloud: CPUParticles3D
var trail: Array[MeshInstance3D] = []
var prism_light := OmniLight3D.new()
var quality := 0
var charge := 0.
var charge_duration := 1.15
var _origin := Vector3.ZERO
var _destination := Vector3.ZERO
var _elapsed := 0.0
var _duration := 0.0
var _wave_time := 0.0
var active := false
signal burst_finished(at: Vector3)

func setup(camera: Camera3D, world: Node3D) -> void:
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
	glow_mat.albedo_color = Color("#ffc46b")
	glow_mat.emission_enabled = true
	glow_mat.emission = Color("#ff9b40")
	glow_mat.emission_energy_multiplier = 2.4
	var sphere := SphereMesh.new()
	sphere.radius = .28
	sphere.height = .56
	sphere.radial_segments = 12
	sphere.rings = 5
	orb = MeshInstance3D.new()
	orb.mesh = sphere
	orb.material_override = glow_mat
	orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(orb)
	# The projectile is a stylized glowing comet without floating rings.
	orb.scale = Vector3(.72,.72,1.35)
	var puff := SphereMesh.new()
	puff.radius = .12
	puff.height = .24
	puff.radial_segments = 7
	puff.rings = 4
	var vapor := StandardMaterial3D.new()
	vapor.albedo_color = Color(.48,.46,.42,.25)
	vapor.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	vapor.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in 6:
		var wisp := _mesh(world,puff,vapor)
		wisp.hide()
		trail.append(wisp)
	world.add_child(prism_light)
	prism_light.light_color = Color("#ffb36a")
	prism_light.omni_range = 4.
	prism_light.shadow_enabled = false
	prism_light.hide()
	orb.hide()
	wave_mat.albedo_color = Color(1.0,.64,.26,.0)
	wave_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wave_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wave_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var burst := SphereMesh.new()
	burst.radius = .5
	burst.height = 1.0
	burst.radial_segments = 16
	burst.rings = 8
	wave = MeshInstance3D.new()
	wave.mesh = burst
	wave.material_override = wave_mat
	wave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(wave)
	wave.hide()
	var core_mesh := SphereMesh.new()
	core_mesh.radius = .42
	core_mesh.height = .84
	core_mesh.radial_segments = 12
	core_mesh.rings = 6
	flash_core = _mesh(world,core_mesh,_luminous(Color("#ffb94b")))
	flash_core.hide()
	sparks = CPUParticles3D.new()
	sparks.one_shot = true
	sparks.emitting = false
	sparks.amount = 18
	sparks.lifetime = .60
	sparks.explosiveness = 1.0
	sparks.spread = 180.
	sparks.initial_velocity_min = 1.6
	sparks.initial_velocity_max = 3.3
	sparks.gravity = Vector3(0,-2.8,0)
	var speck := SphereMesh.new()
	speck.radius = .032
	speck.height = .064
	speck.radial_segments = 6
	speck.rings = 3
	sparks.mesh = speck
	sparks.material_override = glow_mat
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(sparks)
	cloud = CPUParticles3D.new()
	cloud.one_shot = true
	cloud.emitting = false
	cloud.amount = 6
	cloud.lifetime = .72
	cloud.explosiveness = 1.
	cloud.spread = 180.
	cloud.initial_velocity_min = .38
	cloud.initial_velocity_max = 1.1
	cloud.gravity = Vector3(0,.55,0)
	cloud.scale_amount_min = .8
	cloud.scale_amount_max = 2.
	var gray_mesh := SphereMesh.new()
	gray_mesh.radius = .27
	gray_mesh.height = .54
	gray_mesh.radial_segments = 8
	gray_mesh.rings = 4
	cloud.mesh = gray_mesh
	cloud.material_override = vapor
	cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cloud.hide()
	world.add_child(cloud)
	set_detail(quality)
	sparks.hide()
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

func set_detail(level: int) -> void:
	quality = clampi(level,0,3)
	sparks.amount = [10,18,28,38][quality]
	cloud.amount = [3,5,8,10][quality]
	if quality < 2: prism_light.hide()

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

func launch(at: Vector3, destination: Vector3) -> void:
	_origin = at
	_destination = destination
	_elapsed = 0.
	_duration = .33
	orb.global_position = at
	orb.look_at(destination,Vector3.UP)
	orb.show()
	active = true
	prop.position.z = .09
	charge = charge_duration

func advance(delta: float) -> void:
	prop.position.z = move_toward(prop.position.z,0.,delta*.48)
	charge = maxf(0.,charge-delta)
	var cycle := 1.-charge/charge_duration
	charge_shell.position.z = .075 + sin(PI*cycle)*.065
	prop.rotation.x = .09*sin(PI*cycle)
	if active:
		_elapsed += delta
		var amount := clampf(_elapsed/_duration,0.,1.)
		orb.global_position = _origin.lerp(_destination,amount)
		for i in trail.size():
			var t := amount-(i+1)*.045
			var wisp := trail[i]
			wisp.visible = t > 0. and i < [2,3,5,6][quality] and amount < 1.
			if wisp.visible:
				wisp.global_position = _origin.lerp(_destination,t) + Vector3.UP*i*.028
				wisp.scale = Vector3.ONE*(1.+float(i)/5.)
		if amount >= 1.:
			prism_light.global_position = _destination
			prism_light.visible = quality >= 2
			active = false
			orb.hide()
			wave.global_position = _destination
			wave.show()
			_wave_time = .55
			flash_core.global_position = _destination
			flash_core.show()
			cloud.global_position = _destination
			cloud.show()
			cloud.restart()
			cloud.emitting = true
			sparks.global_position = _destination
			sparks.show()
			sparks.restart()
			sparks.emitting = true
			burst_finished.emit(_destination)
	if _wave_time > 0.:
		_wave_time = maxf(0.,_wave_time-delta)
		var progress := 1.-_wave_time/.55
		wave.scale = Vector3.ONE * lerpf(.2,4.8,progress)
		wave_mat.albedo_color = Color(1.,.58,.20,.48*(1.-progress))
		flash_core.scale = Vector3.ONE*lerpf(.65,2.35,smoothstep(0.,.36,progress))
		flash_core.visible = progress < .32 and _wave_time > 0.
		wave.visible = _wave_time > 0.
		prism_light.light_energy = 2.5*(1.-progress)
		prism_light.visible = quality >= 2 and wave.visible

func reset() -> void:
	active = false
	charge = 0.
	prism_light.hide()
	for wisp in trail: wisp.hide()
	_wave_time = 0.
	prop.position.z = 0.
	prop.rotation.x = 0.
	if is_instance_valid(flash_core): flash_core.hide()
	if is_instance_valid(cloud):
		cloud.emitting = false
		cloud.hide()
	if is_instance_valid(orb): orb.hide()
	if is_instance_valid(wave): wave.hide()
	if is_instance_valid(sparks):
		sparks.emitting = false
		sparks.hide()

func _exit_tree() -> void:
	for item in trail:
		if is_instance_valid(item): item.queue_free()
	if is_instance_valid(flash_core): flash_core.queue_free()
	if is_instance_valid(cloud): cloud.queue_free()
	if is_instance_valid(prism_light): prism_light.queue_free()
	if is_instance_valid(orb): orb.queue_free()
	if is_instance_valid(wave): wave.queue_free()
	if is_instance_valid(sparks): sparks.queue_free()
