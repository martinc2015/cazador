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
	split_rng.seed = int(npc.serial)*17839+int(mass_factor*10000.)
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

func set_detail(detailed: bool):
	if high_detail==detailed:
		return
	high_detail = detailed
	for i in range(2,bodies.size()):
		bodies[i].collision_mask = 15 if detailed else 11

# A bit represents the missing joint above a segment. Uncut children retain
# their original constraint and follow the same independently moving island.
var cuts := 0
var group := PackedInt32Array([0,0,0,0,0,0,0,0,0,0])
var still := PackedFloat32Array([0,0,0,0,0,0,0,0,0,0])
var load_per_group := PackedFloat32Array([0,0,0,0,0,0,0,0,0,0])
var split_rng := RandomNumberGenerator.new()

func separate(speed: float, point: Vector3, direct: bool) -> int:
	if speed<10.2:
		return 0
	var added := 0
	var full := direct or speed>=15.85
	var probability := smoothstep(10.,16.,speed)*.76
	for i in range(1,bodies.size()):
		if group[i]!=0:
			continue
		var facing := (bodies[i].global_position-bodies[0].global_position).dot(bodies[0].global_position.direction_to(point))
		var chance := probability*clampf(1.+facing,.62,1.46)
		if not full and split_rng.randf()>chance:
			continue
		# Releasing the joint keeps the body's current transform and momentum.
		joints[i-1].free()
		added |= 1<<i
	if added:
		cuts |= added
		for i in range(1,bodies.size()):
			group[i] = i if cuts & (1<<i) else group[PARENT[i]]
	return added

func impulse(root: int,v: Vector3,prior: Vector3):
	still[root] = 0.
	var pivot := bodies[root].global_position
	var spin := Vector3(split_rng.randf_range(-1.,1.),split_rng.randf_range(-.8,.8),split_rng.randf_range(-1.,1.))*v.length()*.47
	for i in bodies.size():
		if group[i]!=root:
			continue
		var body := bodies[i]
		body.freeze = false
		body.sleeping = false
		if root!=0:
			body.angular_damp = 3.25
			body.linear_damp = .32
		var drift := spin.cross(body.global_position-pivot)
		body.linear_velocity = (body.linear_velocity+prior+v*split_rng.randf_range(.92,1.08)/mass_factor+drift).limit_length(23.)
		body.continuous_cd = true
		body.angular_velocity = (body.angular_velocity+spin*split_rng.randf_range(.7,1.3)).limit_length(19.)

func kick(v: Vector3,prior: Vector3,point: Vector3,direct: bool) -> int:
	quiet = 0.
	grounded = 0.
	var added := separate(v.length(),point,direct)
	impulse(0,v,prior)
	for i in range(1,bodies.size()):
		if added & (1<<i):
			var radial := point.direction_to(bodies[i].global_position)
			var drift := v.rotated(Vector3.UP,split_rng.randf_range(-.54,.54))
			var velocity := drift*.76+(radial+Vector3.UP*.6)*v.length()*.33
			impulse(i,velocity,prior)
	contact.launch(bodies)
	return added

func rest_groups(dt: float) -> bool:
	var done := true
	for root in bodies.size():
		if group[root]!=root or bodies[root].freeze:
			continue
		var limit := 3.5 if root==0 else 2.
		var slow := bodies[root].linear_velocity.length_squared()<.075
		still[root] = still[root]+dt if slow and load_per_group[root]<limit else 0.
		if still[root]<(.55 if high_detail else .31):
			done = false
			continue
		for i in bodies.size():
			if group[i]!=root:
				continue
			var b := bodies[i]
			b.linear_velocity = Vector3.ZERO
			b.angular_velocity = Vector3.ZERO
			b.sleeping = true
			b.freeze = true
		if root==0 and not contact.support.is_empty():
			settled.emit(contact.support,npc.serial)
	return done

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
	var bounds := AABB(pos,Vector3.ZERO)
	load_per_group.fill(0.)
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
		var kinetic := body.mass*(body.linear_velocity.length_squared()+.015*body.angular_velocity.length_squared())
		energy += kinetic
		if cuts:
			load_per_group[group[i]] += kinetic
			bounds = bounds.expand(body.global_position)
			# Slow separated pieces remain discrete as they roll. Every
			# new impulse enables CCD again before the next integration.
			if group[i]!=0 and body.continuous_cd and body.linear_velocity.length_squared()<2.25 and body.global_position.y<.55:
				body.continuous_cd = false
		var m := inv*body.global_transform*bind[i]
		for k in 3:
			image.set_pixel(3*i+k,npc.serial,Color(m.basis.x[k],m.basis.y[k],m.basis.z[k],m.origin[k]))
	if cuts:
		npc.segment_bounds = bounds.grow(.85)
		image.set_pixel(30,npc.serial,Color(float(cuts),0,0,1))
		return rest_groups(dt)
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
