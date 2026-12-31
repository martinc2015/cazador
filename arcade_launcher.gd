extends Node3D
## Fictional arcade prop and purely visual pulse. No ballistic simulation.
var prop := Node3D.new()
var orb: MeshInstance3D
var wave: MeshInstance3D
var sparks: CPUParticles3D
var glow_mat := StandardMaterial3D.new()
var prop_mat := StandardMaterial3D.new()
var wave_mat := StandardMaterial3D.new()
var petals := Node3D.new()
var spindle := Node3D.new()
var trail: Array[MeshInstance3D] = []
var prism_light := OmniLight3D.new()
var quality := 0
var charge := 0.
var charge_duration := 1.15
var practice := Node3D.new()
var tokens: Array[MeshInstance3D] = []
var token_timers: Array[float] = []
var token_phase := 0.
var _origin := Vector3.ZERO
var _destination := Vector3.ZERO
var _elapsed := 0.0
var _duration := 0.0
var _wave_time := 0.0
var active := false
signal burst_finished(at: Vector3)

func setup(camera: Camera3D, world: Node3D) -> void:
	camera.add_child(self)
	position = Vector3(.225,-.22,-.48)
	prop_mat.albedo_color = Color("#48544c")
	prop_mat.roughness = .68
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("#252c2e")
	dark.roughness = .8
	var accent := StandardMaterial3D.new()
	accent.albedo_color = Color("#d69e55")
	add_child(prop)
	# A chunky, stylized tube silhouette rather than a replica.
	_piece(Vector3(0,0,-.15),.063,.44,prop_mat)
	_piece(Vector3(0,0,-.36),.079,.10,dark)
	_piece(Vector3(0,0,.07),.071,.08,dark)
	_piece(Vector3(0,0,-.23),.068,.025,accent)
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
	var teal := _luminous(Color("#67ffeb"))
	var violet := _luminous(Color("#bda0ff"))
	prop.add_child(spindle)
	spindle.position.z = -.21
	prop.add_child(petals)
	petals.position.z = -.33
	var fin := PrismMesh.new()
	fin.size = Vector3(.038,.035,.25)
	for i in 4:
		var petal := _mesh(petals,fin,teal if i%2 == 0 else accent)
		var angle := TAU*i/4.
		petal.rotation.z = angle
		petal.position = Vector3(-sin(angle)*.082,cos(angle)*.082,0.)
	var hoop := TorusMesh.new()
	hoop.inner_radius = .072
	hoop.outer_radius = .089
	hoop.rings = 18
	hoop.ring_segments = 5
	for i in 3:
		var ring := _mesh(spindle,hoop,violet if i==1 else accent)
		ring.rotation.x = PI*.5
		ring.position.z = i*.045
	var orbit := _mesh(orb,hoop,teal)
	orbit.scale = Vector3.ONE*4.1
	orbit.rotation = Vector3(.5,0,.48)
	var puff := SphereMesh.new()
	puff.radius = .12
	puff.height = .24
	puff.radial_segments = 6
	puff.rings = 3
	for i in 6:
		var wisp := _mesh(world,puff,violet if i%2 else teal)
		wisp.hide()
		trail.append(wisp)
	world.add_child(prism_light)
	prism_light.light_color = Color("#ffbf74")
	prism_light.omni_range = 4.
	prism_light.shadow_enabled = false
	prism_light.hide()
	world.add_child(practice)
	# Three collectible-looking crystals on a floating stand, never NPCs.
	var home := camera.global_position
	var front := -camera.global_basis.z
	var side := camera.global_basis.x
	for i in 3:
		var token := _mesh(practice,hoop,teal)
		token.scale = Vector3.ONE*6.
		token.rotation.x = PI*.5
		token.position = practice.to_local(home + front*(9.+i*.28) + side*(i-1)*1.9)
		tokens.append(token)
		token_timers.append(0.)
		var gem := _mesh(token,fin,violet)
		gem.rotation.x = PI*.5
	practice.hide()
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
	sparks = CPUParticles3D.new()
	sparks.one_shot = true
	sparks.emitting = false
	sparks.amount = 18
	sparks.lifetime = .44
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
	sparks.amount = [8,13,20,26][quality]
	if quality < 2: prism_light.hide()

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
	orb.show()
	active = true
	prop.position.z = .09
	charge = charge_duration

func advance(delta: float) -> void:
	prop.position.z = move_toward(prop.position.z,0.,delta*.48)
	charge = maxf(0.,charge-delta)
	var cycle := 1.-charge/charge_duration
	spindle.position.z = -.21 + sin(PI*cycle)*.10
	petals.rotation.z = TAU*.25*smoothstep(0.,1.,cycle)
	practice.visible = is_visible_in_tree()
	if practice.visible:
		token_phase += delta
		for i in tokens.size():
			token_timers[i] = maxf(0.,token_timers[i]-delta)
			tokens[i].visible = token_timers[i] <= 0.
			tokens[i].rotation.z = token_phase*.75 + i
	if active:
		_elapsed += delta
		var amount := clampf(_elapsed/_duration,0.,1.)
		orb.global_position = _origin.lerp(_destination,amount)
		orb.rotation.z = amount*TAU
		for i in trail.size():
			var t := amount-(i+1)*.045
			var wisp := trail[i]
			wisp.visible = t > 0. and i < [2,3,5,6][quality] and amount < 1.
			if wisp.visible:
				wisp.global_position = _origin.lerp(_destination,t) + Vector3.UP*i*.028
				wisp.scale = Vector3.ONE*(1.-float(i)/8.)
		if amount >= 1.:
			for i in tokens.size():
				if practice.visible and tokens[i].visible and tokens[i].global_position.distance_squared_to(_destination)<.81:
					token_timers[i] = 2.25
					tokens[i].hide()
			prism_light.global_position = _destination
			prism_light.visible = quality >= 2
			active = false
			orb.hide()
			wave.global_position = _destination
			wave.show()
			_wave_time = .42
			sparks.global_position = _destination
			sparks.show()
			sparks.restart()
			sparks.emitting = true
			burst_finished.emit(_destination)
	if _wave_time > 0.:
		_wave_time = maxf(0.,_wave_time-delta)
		var progress := 1.-_wave_time/.42
		wave.scale = Vector3.ONE * lerpf(.2,4.8,progress)
		wave_mat.albedo_color = Color(1.,.64,.26,.34*(1.-progress))
		wave.visible = _wave_time > 0.
		prism_light.light_energy = 1.9*(1.-progress)
		prism_light.visible = quality >= 2 and wave.visible

func reset() -> void:
	active = false
	charge = 0.
	prism_light.hide()
	practice.hide()
	for wisp in trail: wisp.hide()
	_wave_time = 0.
	prop.position.z = 0.
	if is_instance_valid(orb): orb.hide()
	if is_instance_valid(wave): wave.hide()
	if is_instance_valid(sparks):
		sparks.emitting = false
		sparks.hide()

func _exit_tree() -> void:
	for item in trail:
		if is_instance_valid(item): item.queue_free()
	if is_instance_valid(practice): practice.queue_free()
	if is_instance_valid(prism_light): prism_light.queue_free()
	if is_instance_valid(orb): orb.queue_free()
	if is_instance_valid(wave): wave.queue_free()
	if is_instance_valid(sparks): sparks.queue_free()
