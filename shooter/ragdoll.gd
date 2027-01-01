extends Node3D
# Indices match PedestrianSight's animated capsules. Hands and shoes follow
# the distal segment. The renderer applies deltas AFTER frozen gait skinning.
const PARTS = [1,0,2,3,5,6,7,8,10,11]
const PARENT = [-1,0,0,2,0,4,0,6,0,8]
var joints: Array[ConeTwistJoint3D] = []
var high_detail := true
var bodies: Array[RigidBody3D] = []
var bind: Array[Transform3D] = []
var npc: Dictionary
var base: Transform3D
var mass_factor := randf_range(.84,1.17)
var contact := preload("res://shooter/body_contact.gd").new()
var quiet := 0.
var grounded := 0.
signal collision(event: Dictionary, serial: int)
signal settled(event: Dictionary, serial: int)

# Allocate the ten shapes once, away from the camera. Disabling filters
# keeps the empty rigs out of queries until an actor takes ownership.
func reserve(player: CharacterBody3D):
	var mat := PhysicsMaterial.new()
	mat.friction = .72
	mat.bounce = .105
	for i in PARTS.size():
		var body := RigidBody3D.new()
		body.mass = [31.,5.,3.,2.,9.,5.,3.,2.,9.,5.][i]*mass_factor
		body.max_contacts_reported = 2
		body.collision_layer = 0
		body.collision_mask = 0
		body.freeze = true
		body.position = Vector3(i*3.,-200.,get_index()*3.)
		body.angular_damp = 1.65
		body.linear_damp = .18
		body.physics_material_override = mat
		var shape := CollisionShape3D.new()
		shape.shape = CapsuleShape3D.new()
		body.add_child(shape)
		add_child(body)
		body.add_collision_exception_with(player)
		for other in bodies:
			body.add_collision_exception_with(other)
		bodies.append(body)
		if i == 0:
			continue
		var joint := ConeTwistJoint3D.new()
		joint.swing_span = [.0,.56,1.46,1.25,1.05,1.14,1.46,1.25,1.05,1.14][i]
		joint.twist_span = .42
		add_child(joint)
		joints.append(joint)

func build(person: Dictionary, boxes: Array, pose: Transform3D, detailed: bool):
	npc = person
	base = pose
	high_detail = detailed
	for i in PARTS.size():
		var box: Array = boxes[PARTS[i]]
		var a: Vector3 = box[0]
		var b: Vector3 = box[1]
		var body := bodies[i]
		var capsule: CapsuleShape3D = body.get_child(0).shape
		capsule.radius = box[2]*.92
		capsule.height = maxf(2*capsule.radius,a.distance_to(b)+capsule.radius*(1.35 if i==0 else .55))
		body.global_transform = Transform3D(Basis(Quaternion(Vector3.UP,(b-a).normalized())),(a+b)*.5)
		body.collision_layer = 4
		body.collision_mask = 15 if detailed or i<2 else 11
		bind.append(body.global_transform.affine_inverse()*base)
		if i>0:
			var joint := joints[i-1]
			joint.global_transform = Transform3D(body.global_basis*Basis(Vector3.BACK,PI*.5),a)
			joint.node_a = joint.get_path_to(bodies[PARENT[i]])
			joint.node_b = joint.get_path_to(body)

func kick(v: Vector3, prior: Vector3):
	quiet = 0.
	grounded = 0.
	var spin := Vector3(randf_range(-1.,1.),randf_range(-.8,.8),randf_range(-1.,1.))*v.length()*.47
	for body in bodies:
		body.freeze = false
		body.sleeping = false
		body.linear_velocity = (body.linear_velocity+prior+v*randf_range(.92,1.08)/mass_factor+spin.cross(body.global_position-bodies[0].global_position)).limit_length(23.)
		body.continuous_cd = true
		body.angular_velocity = spin*randf_range(.7,1.3)

	contact.launch(bodies)

func sync(image: Image, dt: float) -> bool:
	var trunk := bodies[0]
	var pos := trunk.global_position
	var speed := trunk.linear_velocity
	var report := contact.read(bodies,dt)
	if not report.is_empty():
		collision.emit(report,npc.serial)
	var root := trunk.global_transform*bind[0]
	npc.rest_pose = root
	npc.render_pos = Vector2(pos.x,pos.z)
	var inv := root.affine_inverse()
	var energy := 0.
	for i in bodies.size():
		var body := bodies[i]
		# The district has no sublevels. A joint correction can bypass CCD
		# and push a small capsule through the thin road during a pileup.
		if body.global_position.y < .025:
			var fixed := body.global_position
			fixed.y = .055
			body.global_position = fixed
			var velocity := body.linear_velocity
			velocity.y = maxf(0.,velocity.y)
			body.linear_velocity = velocity*.65
		energy += body.mass*(body.linear_velocity.length_squared()+.015*body.angular_velocity.length_squared())
		var m := inv*body.global_transform*bind[i]
		for k in 3:
			image.set_pixel(3*i+k,npc.serial,Color(m.basis.x[k],m.basis.y[k],m.basis.z[k],m.origin[k]))
	quiet = quiet+dt if energy < 2.8 and speed.length_squared()<.06 else 0.
	grounded = grounded+dt if speed.length_squared()<.025 and trunk.angular_velocity.length_squared()<.15 else 0.
	if quiet > (.55 if high_detail else .27) or grounded>1.65:
		for body in bodies:
			body.linear_velocity = Vector3.ZERO
			body.angular_velocity = Vector3.ZERO
			body.sleeping = true
			body.freeze = true
		if not contact.support.is_empty():
			settled.emit(contact.support,npc.serial)
		return true
	return false
