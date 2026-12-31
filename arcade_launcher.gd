extends Node3D
## Fictional arcade prop and purely visual pulse. No ballistic simulation.
var prop := Node3D.new()
var orb: MeshInstance3D
var wave: MeshInstance3D
var sparks: CPUParticles3D
var glow_mat := StandardMaterial3D.new()
var prop_mat := StandardMaterial3D.new()
var wave_mat := StandardMaterial3D.new()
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
	sphere.radius = .17
	sphere.height = .34
	orb = MeshInstance3D.new()
	orb.mesh = sphere
	orb.material_override = glow_mat
	orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(orb)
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
	sparks.hide()
	hide()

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

func advance(delta: float) -> void:
	prop.position.z = move_toward(prop.position.z,0.,delta*.48)
	if active:
		_elapsed += delta
		var amount := clampf(_elapsed/_duration,0.,1.)
		orb.global_position = _origin.lerp(_destination,amount)
		if amount >= 1.:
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

func reset() -> void:
	active = false
	_wave_time = 0.
	prop.position.z = 0.
	if is_instance_valid(orb): orb.hide()
	if is_instance_valid(wave): wave.hide()
	if is_instance_valid(sparks):
		sparks.emitting = false
		sparks.hide()

func _exit_tree() -> void:
	if is_instance_valid(orb): orb.queue_free()
	if is_instance_valid(wave): wave.queue_free()
	if is_instance_valid(sparks): sparks.queue_free()
