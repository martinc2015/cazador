extends Node3D
# Body order follows segment_of() in people.gdshader, independent of the
# extra foot entries in the weapon hitboxes. All landmarks are in metres.
const PARENT = [-1,0,0,2,0,4,0,6,0,8]
const MASS = [34.,5.3,2.4,1.65,8.7,4.6,2.4,1.65,8.7,4.6]
# Fraction along each segment, proximal to distal. The shin includes the shoe.
const BALANCE = [.5,.5,.44,.43,.44,.55,.44,.43,.44,.55]
const WORLD_MASK := 1 | 2 | 8 | 16 | 32
const BODY_MASK := 4
const FLIGHT_DAMP := 1.05
const ROLL_DAMP := 3.25
const RADII = [.158,.132,.066,.053,.099,.068,.066,.053,.099,.068]
const HINGES = [3,5,7,9]
var joints: Array[Joint3D] = []
var high_detail := true
var bodies: Array[RigidBody3D] = []
var bind: Array[Transform3D] = []
var anchors := PackedVector3Array()
var corrections: Array[Transform3D] = []
var axes := PackedVector3Array()
var reference: Array[Quaternion] = []
var rotations: Array[Quaternion] = []
var proportions := Vector3.ONE
var age := 0.
var npc: Dictionary
var base: Transform3D
var mass_factor := randf_range(.84,1.17)
var contact := preload("res://shooter/body_contact.gd").new()
var quiet := 0.
var grounded := 0.
signal collision(event: Dictionary, serial: int)
signal settled(event: Dictionary, serial: int)

# Allocate the ten bodies once, away from the camera. Disabling filters
# keeps the empty rigs out of queries until an actor takes ownership.
func reserve(player: CharacterBody3D):
	var mat := PhysicsMaterial.new()
	mat.friction = .72
	mat.bounce = .018
	for i in PARENT.size():
		var body := RigidBody3D.new()
		body.mass = MASS[i]*mass_factor
		body.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
		body.max_contacts_reported = 2
		body.collision_layer = 0
		body.collision_mask = 0
		body.freeze = true
		body.position = Vector3(i*3.,-200.,get_index()*3.)
		body.angular_damp = 1.65 if i in HINGES else FLIGHT_DAMP
		body.linear_damp = .06
		body.physics_material_override = mat
		var shape := CollisionShape3D.new()
		shape.shape = CapsuleShape3D.new()
		body.add_child(shape)
		# The sole follows the ankle without adding a rigid body or a free joint.
		if i == 5 or i == 9:
			var shoe := CollisionShape3D.new()
			shoe.shape = CapsuleShape3D.new()
			body.add_child(shoe)
		add_child(body)
		body.add_collision_exception_with(player)
		for other in bodies:
			body.add_collision_exception_with(other)
		bodies.append(body)
		if i == 0:
			continue
		var joint: Joint3D
		if i in HINGES:
			var hinge := HingeJoint3D.new()
			hinge.set_flag(HingeJoint3D.FLAG_USE_LIMIT,true)
			hinge.set_param(HingeJoint3D.PARAM_LIMIT_RELAXATION,.9)
			joint = hinge
		else:
			var cone := ConeTwistJoint3D.new()
			var shoulder := i == 2 or i == 6
			cone.swing_span = deg_to_rad(28. if i == 1 else (39. if shoulder else 30.))
			cone.twist_span = deg_to_rad(36. if i == 1 else (40. if shoulder else 21.))
			joint = cone
		add_child(joint)
		joints.append(joint)

# Sample joint centres from the same palette and stride as the skin. The
# wrist stays in its animated orientation relative to the forearm. The last
# point of each distal segment describes the contact end, not another pivot.
static func landmarks(sight, person: Dictionary, pose: Transform3D) -> Array:
	var n := {"type":person.type,"gait":person.gait,"stride_phase":person.fall_phase}
	var pelvis: Vector3 = pose*sight._pose(n,0,Vector3(0,.93,.01))
	var chest: Vector3 = pose*sight._pose(n,1,Vector3(0,1.365,.025))
	var neck: Vector3 = pose*sight._pose(n,1,Vector3(0,1.49,.02))
	var head: Vector3 = pose*sight._pose(n,2,Vector3(0,1.69,.04))
	var parts := [[pelvis,chest],[neck,head]]
	for side in [1,-1]:
		var arm := 6 if side == 1 else 12
		var leg := arm-3
		var shoulder: Vector3 = pose*sight._pose(n,arm,Vector3(side*.18,1.403,.023))
		var elbow: Vector3 = pose*sight._pose(n,arm,Vector3(side*.243,1.16,.025))
		var wrist: Vector3 = pose*sight._pose(n,arm+1,Vector3(side*.305,.99,.195))
		var palm: Vector3 = pose*sight._pose(n,arm+2,Vector3(side*.295,.88,.28))
		var hip: Vector3 = pose*sight._pose(n,0,Vector3(side*.107,.924,.007))
		var knee: Vector3 = pose*sight._pose(n,leg,Vector3(side*.15,.512,.04))
		var ankle: Vector3 = pose*sight._pose(n,leg+1,Vector3(side*.19,.085,.023))
		var heel: Vector3 = pose*sight._pose(n,leg+2,Vector3(side*.19,.055,.005))
		var toe: Vector3 = pose*sight._pose(n,leg+2,Vector3(side*.19,.055,.187))
		parts.append_array([[shoulder,elbow],[elbow,wrist,palm],[hip,knee],[knee,ankle,heel,toe]])
	return parts

func _hinge(hinge: HingeJoint3D, anchor: Vector3, upper: Vector3, lower: Vector3, knee: bool):
	# GodotPhysics measures A relative to B about the frame's Z axis.
	# The hinge starts at zero in the captured gait, not at full extension.
	var axis := base.basis.x.normalized().slide(upper).normalized()
	if knee:
		axis = -axis
	var flex := upper.signed_angle_to(lower.slide(axis).normalized(),axis)
	var max_flex := deg_to_rad(121. if knee else 132.)
	flex = clampf(flex,0.,max_flex)
	hinge.global_transform = Transform3D(Basis(upper,upper.cross(axis),-axis),anchor)
	hinge.set_param(HingeJoint3D.PARAM_LIMIT_LOWER,minf(0.,deg_to_rad(4.)-flex))
	hinge.set_param(HingeJoint3D.PARAM_LIMIT_UPPER,max_flex-flex)

func build(person: Dictionary, sight, pose: Transform3D, detailed: bool, stride_rate := 0.):
	npc = person
	split_rng.seed = int(npc.serial)*17839+int(mass_factor*10000.)
	base = pose
	high_detail = detailed
	var parts := landmarks(sight,person,pose)
	var local := base.affine_inverse()
	corrections.resize(parts.size())
	axes.resize(parts.size())
	reference.resize(parts.size())
	rotations.resize(parts.size())
	proportions = base.basis.get_scale()
	var unturn := base.basis.orthonormalized().transposed()
	for i in PARENT.size():
		var part: Array = parts[i]
		var a: Vector3 = part[0]
		var b: Vector3 = part[2] if part.size()==3 else part[1]
		var body := bodies[i]
		var capsule: CapsuleShape3D = body.get_child(0).shape
		capsule.radius = RADII[i]*person.wide
		var cap := 1.35 if i == 0 else (.65 if i == 1 else (1.85 if part.size()==3 else 1.05))
		capsule.height = maxf(2*capsule.radius,a.distance_to(b)+capsule.radius*cap)
		body.global_transform = Transform3D(Basis(Quaternion(Vector3.UP,(b-a).normalized())),(a+b)*.5)
		body.center_of_mass = Vector3.UP*(BALANCE[i]-.5)*a.distance_to(b)
		if part.size()==4:
			var shoe: CollisionShape3D = body.get_child(1)
			var heel: Vector3 = part[2]
			var toe: Vector3 = part[3]
			shoe.shape.radius = .052*person.wide
			shoe.shape.height = heel.distance_to(toe)+2.*shoe.shape.radius
			shoe.global_transform = Transform3D(Basis(Quaternion(Vector3.UP,heel.direction_to(toe))),(heel+toe)*.5)
		body.collision_layer = BODY_MASK
		body.collision_mask = WORLD_MASK | BODY_MASK if detailed or i<2 else WORLD_MASK
		bind.append(body.global_transform.affine_inverse()*base)
		anchors.append(local*a)
		if i>0:
			var joint := joints[i-1]
			if joint is HingeJoint3D:
				_hinge(joint,a,bodies[PARENT[i]].global_basis.y,a.direction_to(part[1]),i==5 or i==9)
			else:
				joint.global_transform = Transform3D(body.global_basis*Basis(Vector3.BACK,PI*.5),a)
			joint.node_a = joint.get_path_to(bodies[PARENT[i]])
			joint.node_b = joint.get_path_to(body)
			if joint is HingeJoint3D:
				axes[i] = unturn*(-joint.global_basis.z)
			else:
				var axis := a.direction_to(b)
				var neutral := axis if i==1 else _center_cone(joint,i,axis)
				axes[i] = unturn*neutral
				reference[i] = Quaternion(axes[i].normalized(),(unturn*axis).normalized())

	# A new impulse may interrupt a procedural fall. Keep its frozen stride
	# and transfer the displayed bone transforms, including wrist orientation.
	if person.has("landing_local"):
		for i in bodies.size():
			bodies[i].global_transform = pose*person.landing_local[i]*bind[i].affine_inverse()
		person.erase("landing_local")
		person.erase("landing_plan")
		person.erase("landing_pose")
	elif stride_rate>0.:
		_inherit_stride(sight,stride_rate)

# Estimate local momentum over the last animation step, including phase wrap.
# Remove the mean translation because kick already inherits route velocity.
func _inherit_stride(sight, rate: float):
	var previous := landmarks(sight,{"type":npc.type,"gait":npc.gait,
		"fall_phase":fposmod(npc.fall_phase-rate/60.,1.)},base)
	var turn := Vector3.UP*clampf(npc.get("yaw_rate",0.),-3.,3.)
	var mean := Vector3.ZERO
	var total := 0.
	for i in bodies.size():
		var body := bodies[i]
		var end := 2 if previous[i].size()==3 else 1
		var a: Vector3 = previous[i][0]
		var b: Vector3 = previous[i][end]
		var axis := a.direction_to(b)
		var center := body.to_global(body.center_of_mass)
		var velocity := (center-a.lerp(b,BALANCE[i]))*60.
		velocity += turn.cross(center-base.origin)
		body.linear_velocity = velocity
		body.angular_velocity = (axis.cross(body.global_basis.y)*60.+turn).limit_length(12.)
		mean += velocity*body.mass
		total += body.mass
	mean /= total
	for body in bodies:
		body.linear_velocity -= mean

func inherit_fall(sim: Dictionary):
	var omega: Vector3 = sim.w
	for body in bodies:
		body.angular_velocity = omega
		body.linear_velocity = sim.vel+omega.cross(body.to_global(body.center_of_mass)-sim.origin)

# Centre the swing cone on the anatomy, not the instantaneous walk angle.
# Offset it outwards to allow abduction but restrict crossing the midline.
func _center_cone(joint: ConeTwistJoint3D, i: int, axis: Vector3) -> Vector3:
	var shoulder := i==2 or i==6
	var side := -1. if i<6 else 1.
	var outward := .61 if shoulder else .23
	var neutral := base.basis.orthonormalized()*Vector3(side*outward,-1.,-.26).normalized()
	var frame := joint.global_transform
	var parent_frame := Transform3D(Basis(Quaternion(axis,neutral))*frame.basis,frame.origin)
	var trunk := bodies[0]
	var child := bodies[i]
	var rid := joint.get_rid()
	PhysicsServer3D.joint_make_cone_twist(rid,trunk.get_rid(),trunk.global_transform.affine_inverse()*parent_frame,
		child.get_rid(),child.global_transform.affine_inverse()*frame)
	PhysicsServer3D.cone_twist_joint_set_param(rid,PhysicsServer3D.CONE_TWIST_JOINT_SWING_SPAN,joint.swing_span)
	PhysicsServer3D.cone_twist_joint_set_param(rid,PhysicsServer3D.CONE_TWIST_JOINT_TWIST_SPAN,joint.twist_span)
	return neutral

func set_detail(detailed: bool):
	if high_detail==detailed:
		return
	high_detail = detailed
	for i in range(2,bodies.size()):
		bodies[i].collision_mask = WORLD_MASK | BODY_MASK if detailed else WORLD_MASK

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

# Relative exposure per unit mass. A free hand leads the heavier upper arm.
const RESPONSE = [1.,1.03,1.09,1.18,.94,1.08,1.09,1.18,.94,1.08]

func impulse(root: int,v: Vector3,prior: Vector3,point: Vector3):
	still[root] = 0.
	var center := Vector3.ZERO
	var total := 0.
	var response := 0.
	for i in bodies.size():
		if group[i]!=root:
			continue
		var body := bodies[i]
		center += body.to_global(body.center_of_mass)*body.mass
		total += body.mass
		response += RESPONSE[i]*body.mass
	center /= total
	response /= total
	# Approximate the pressure centre on the exposed side of the trunk.
	# Only the component perpendicular to the launch can produce a turn.
	var trunk := bodies[root]
	var delta := v/mass_factor
	var lever := (trunk.global_position-center)*.24
	var toward := center.direction_to(point)
	lever += trunk.global_basis.y*toward.dot(trunk.global_basis.y)*RADII[root]
	lever += trunk.global_basis*Vector3(split_rng.randf_range(-.055,.055),
		split_rng.randf_range(-.065,.065),split_rng.randf_range(-.055,.055))
	var torque := lever.cross(delta)
	var axis := torque.normalized()
	var inertia := 0.
	for i in bodies.size():
		if group[i]==root:
			var body := bodies[i]
			var offset := body.to_global(body.center_of_mass)-center
			inertia += body.mass*(offset.cross(axis).length_squared()+.5*RADII[i]*RADII[i])
	var spin := torque*total/inertia
	var limit := 4.2 if root==0 else 9.
	spin /= sqrt(1.+spin.length_squared()/(limit*limit))
	# Both the differential push and rotation have zero net translation.
	# Keep existing momentum on reimpact, including newly separated limbs.
	for i in bodies.size():
		if group[i]!=root:
			continue
		var body := bodies[i]
		body.freeze = false
		body.sleeping = false
		if root!=0:
			body.angular_damp = ROLL_DAMP
			body.linear_damp = .32
		elif i==0:
			body.angular_damp = FLIGHT_DAMP
		var drift := spin.cross(body.to_global(body.center_of_mass)-center)
		body.linear_velocity = (body.linear_velocity+prior+delta*(RESPONSE[i]/response)+drift).limit_length(23.)
		body.continuous_cd = true
		body.angular_velocity = (body.angular_velocity+spin).limit_length(19.)

func kick(v: Vector3,prior: Vector3,point: Vector3,direct: bool) -> int:
	quiet = 0.
	grounded = 0.
	var added := separate(v.length(),point,direct)
	impulse(0,v,prior,point)
	for i in range(1,bodies.size()):
		if added & (1<<i):
			var radial := point.direction_to(bodies[i].global_position)
			var drift := v.rotated(Vector3.UP,split_rng.randf_range(-.54,.54))
			var velocity := drift*.76+(radial+Vector3.UP*.6)*v.length()*.33
			impulse(i,velocity,prior,point)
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

# Emergency stop for penetrations below the thin street slab after a pileup.
# Normal surface contact and restitution stay with the physics solver.
func _recover(body: RigidBody3D):
	var capsule: CapsuleShape3D = body.get_child(0).shape
	var fixed := body.global_position
	fixed.y = capsule.radius+absf(body.global_basis.y.y)*(.5*capsule.height-capsule.radius)
	body.global_position = fixed
	var velocity := body.linear_velocity
	velocity.y = maxf(0.,velocity.y)
	body.linear_velocity = velocity*.65

# A contact can briefly drive the solver past a stop. Project the displayed
# rotation onto the permitted hinge or swing/twist interval. Work in metres
# so wide and tall characters retain the same angular limits.
func _limited(i: int, q: Quaternion) -> Quaternion:
	var axis := axes[i]
	var joint := joints[i-1]
	if joint is HingeJoint3D:
		var angle := wrapf(2.*atan2(Vector3(q.x,q.y,q.z).dot(axis),q.w),-PI,PI)
		return Quaternion(axis,clampf(angle,joint.get_param(HingeJoint3D.PARAM_LIMIT_LOWER),
			joint.get_param(HingeJoint3D.PARAM_LIMIT_UPPER)))
	var cone: ConeTwistJoint3D = joint
	var relative := q*reference[i]
	var axial := Vector3(relative.x,relative.y,relative.z).dot(axis)
	var turn := wrapf(2.*atan2(axial,relative.w),-PI,PI)
	var direction := relative*axis
	var swing := axis.angle_to(direction)
	if absf(turn)<=cone.twist_span and swing<=cone.swing_span:
		return q
	var tilt := Quaternion(axis,direction.normalized())
	if swing>cone.swing_span:
		tilt = Quaternion.IDENTITY.slerp(tilt,cone.swing_span/swing)
	return tilt*Quaternion(axis,clampf(turn,-cone.twist_span,cone.twist_span))*reference[i].inverse()

func sync(image: Image, dt: float) -> bool:
	age += dt
	var weight := smoothstep(0.,.14,age)
	var unscale := proportions.inverse()
	var trunk := bodies[0]
	if trunk.global_position.y < .025:
		_recover(trunk)
	var pos := trunk.global_position
	var speed := trunk.linear_velocity
	var report := contact.read(bodies,dt)
	if cuts and not trunk.freeze:
		# A detached thigh cannot support the trunk. Increase rolling resistance
		# only while its own group has a slow, load-bearing contact.
		if not contact.support.is_empty() and group[contact.support.part]!=0:
			contact.support.clear()
		var rolling := not contact.support.is_empty() and speed.length_squared()<9.
		var damp := ROLL_DAMP if rolling else FLIGHT_DAMP
		if not is_equal_approx(trunk.angular_damp,damp):
			trunk.angular_damp = damp
	if not report.is_empty():
		collision.emit(report,npc.serial)
	var root := trunk.global_transform*bind[0]
	npc.rest_pose = root
	npc.render_pos = Vector2(pos.x,pos.z)
	var inv := root.affine_inverse()
	var energy := 0.
	var static_root := trunk.freeze and dt>0.
	var row: int = npc.serial
	var bounds := AABB(pos,Vector3.ZERO)
	load_per_group.fill(0.)
	for i in bodies.size():
		var body := bodies[i]
		var world := body.global_transform
		if cuts:
			bounds = bounds.expand(world.origin)
			if static_root and body.freeze:
				continue
		if world.origin.y < .025:
			_recover(body)
			world = body.global_transform
		var speed_sq := body.linear_velocity.length_squared()
		if speed_sq<2.25 and world.origin.y<.55 and body.continuous_cd:
			body.continuous_cd = false
		var kinetic := body.mass*(speed_sq+.015*body.angular_velocity.length_squared())
		if cuts:
			load_per_group[group[i]] += kinetic
		else:
			energy += kinetic
		var m := inv*world*bind[i]
		# Solve residual translation in parent order, retaining physical rotation.
		# Across a released joint each island must keep its own translation.
		if i==0:
			rotations[i] = Quaternion.IDENTITY
		elif group[i]!=i:
			var current := m.basis.scaled(proportions).scaled_local(unscale).get_rotation_quaternion()
			var parent := rotations[PARENT[i]]
			var limited := parent*_limited(i,parent.inverse()*current)
			rotations[i] = current.slerp(limited,weight) if weight<1. else limited
			m.basis = Basis(rotations[i]).scaled(unscale).scaled_local(proportions)
			var pivot := anchors[i]
			m.origin = corrections[PARENT[i]]*pivot-m.basis*pivot
		elif i%2==0 and group[i+1]==i:
			# An isolated part has no child frame to propagate.
			rotations[i] = m.basis.scaled(proportions).scaled_local(unscale).get_rotation_quaternion()
		corrections[i] = m
		write_part(image,row,i,m)
	if cuts:
		npc.segment_bounds = bounds.grow(.85)
		image.set_pixel(30,npc.serial,Color(float(cuts),0,0,1))
		return rest_groups(dt)
	quiet = quiet+dt if energy < 2.8 and speed.length_squared()<.06 else 0.
	grounded = grounded+dt if energy<6. and speed.length_squared()<.025 and trunk.angular_velocity.length_squared()<.15 else 0.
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

static func write_part(image: Image, row: int, i: int, m: Transform3D):
	var x := m.basis.x
	var y := m.basis.y
	var z := m.basis.z
	var t := m.origin
	image.set_pixel(3*i,row,Color(x.x,y.x,z.x,t.x))
	image.set_pixel(3*i+1,row,Color(x.y,y.y,z.y,t.y))
	image.set_pixel(3*i+2,row,Color(x.z,y.z,z.z,t.z))
