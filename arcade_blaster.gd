extends Node3D
## The prop is a miniature within the collision capsule. Aim and camera remain independent.
const SCALE := .257
var detail := 0
var player: CharacterBody3D
var model := MeshInstance3D.new()
var flare := MeshInstance3D.new()
var bloom := ShaderMaterial.new()
var smoke := CPUParticles3D.new()
var brass: Array[MeshInstance3D] = []
var life := PackedFloat32Array()
var recoil := .0
var speed := .0
var tilt := .0
var drift := Vector2.ZERO
var last := Vector2.ZERO
var sequence := 0

func setup(p: CharacterBody3D) -> void:
	player = p
	scale = Vector3.ONE*SCALE
	var prop := preload("res://shooter/prop.gd").new()
	model.mesh = prop.build()
	var metal := ShaderMaterial.new()
	metal.shader = preload("res://shooter/receiver.gdshader")
	metal.set_shader_parameter("wear",load("res://shooter/mineral.res"))
	model.material_override = metal
	model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(model)
	var quad := QuadMesh.new()
	quad.size = Vector2(.55,.55)
	flare.mesh = quad
	bloom.shader = preload("res://shooter/flare.gdshader")
	flare.material_override = bloom
	flare.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	model.add_child(flare)
	flare.position = Vector3(0,0,-.66)
	flare.hide()
	smoke.emitting = false
	smoke.one_shot = true
	smoke.amount = 12
	smoke.lifetime = .53
	smoke.explosiveness = .51
	smoke.local_coords = true
	smoke.direction = Vector3(.18,.55,-.41)
	smoke.initial_velocity_min = .24
	smoke.initial_velocity_max = .61
	smoke.gravity = Vector3(0,.36,0)
	smoke.color_ramp = Gradient.new()
	smoke.color_ramp.colors = PackedColorArray([Color(.68,.63,.59,.22),Color(.48,.47,.45,0)])
	smoke.scale_amount_curve = Curve.new()
	smoke.scale_amount_curve.add_point(Vector2(.0,.26))
	smoke.scale_amount_curve.add_point(Vector2(1.,1.))
	smoke.mesh = quad
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var vapor := ShaderMaterial.new()
	vapor.shader = preload("res://shooter/smoke.gdshader")
	vapor.set_shader_parameter("grain",load("res://shooter/mineral.res"))
	smoke.material_override = vapor
	add_child(smoke)
	var casing := CylinderMesh.new()
	casing.radial_segments = 10
	casing.rings = 0
	casing.top_radius = .009
	casing.bottom_radius = .010
	casing.height = .042
	var shell := StandardMaterial3D.new()
	shell.metallic = .79
	shell.roughness = .31
	shell.albedo_color = Color("#d9a04e")
	for i in 5:
		var case_mesh := MeshInstance3D.new()
		case_mesh.mesh = casing
		case_mesh.material_override = shell
		case_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		case_mesh.hide()
		add_child(case_mesh)
		brass.append(case_mesh)
		life.append(.0)
	reset()

func reset() -> void:
	last = Vector2(player.rotation.y,player.head.rotation.x)
	drift = Vector2.ZERO
	speed = 0.
	recoil = 0.
	flare.hide()
	smoke.emitting = false
	life.fill(0.)
	for item in brass:
		item.hide()
	_process(0.)

func set_detail(value: int) -> void:
	detail = value

func fire() -> Vector3:
	sequence += 1
	speed += 28.
	tilt = sin(sequence*2.4)
	bloom.set_shader_parameter("angle",sequence*1.74)
	bloom.set_shader_parameter("energy",1.)
	flare.show()
	if detail > 0:
		smoke.position = model.transform*flare.position
		if not smoke.emitting:
			smoke.restart()
			smoke.emitting = true
		var slot := sequence%brass.size()
		life[slot] = .52
		brass[slot].show()
	return flare.global_position

func _process(dt: float) -> void:
	if not visible or not player:
		return
	# Analytic damped spring, independent of physics frequency.
	var decay := exp(-25.*dt)
	var temp := (speed+25.*recoil)*dt
	speed = (speed-25.*temp)*decay
	recoil = (recoil+temp)*decay
	var view := Vector2(player.rotation.y,player.head.rotation.x)
	drift = (drift+(view-last).limit_length(.08)).limit_length(.17)*exp(-dt*10.)
	last = view
	var step := float(player.bob)
	var weight := minf(1.,player.velocity.length()*.22)
	var aspect := get_viewport().get_visible_rect().size.aspect()
	var offset := minf(.193,.196*aspect)
	model.position = Vector3(offset+weight*.009*sin(step*.5)+drift.x*.09,-.259+weight*.007*cos(step)-drift.y*.09,.078*recoil-.45)
	model.rotation = Vector3(.058+.188*recoil,.138+tilt*recoil*.04,-.052+.085*tilt*recoil+.21*drift.x)
	if flare.visible:
		var energy := float(bloom.get_shader_parameter("energy"))-dt*19.
		bloom.set_shader_parameter("energy",maxf(.0,energy))
		flare.visible = energy>0.
	for i in life.size():
		if life[i]<=0.:
			continue
		life[i] -= dt
		var t := .52-life[i]
		brass[i].position = model.position+Vector3(.075+t*(1.45+i*.12),.026+1.55*t-5.8*t*t,-.13+t*.55)
		brass[i].rotation = Vector3(t*24.,t*18.,i+t*36.)
		brass[i].visible = life[i]>0.
