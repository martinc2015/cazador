extends SceneTree
## Run at --fixed-fps 60. Only the floor, test rigs and a collision exclusion
## are present. No weapon, district, input, audio or camera is required.
const Rig := preload("res://shooter/ragdoll.gd")
const Crowd := preload("res://crowd.gd")
const Sight := preload("res://pedestrian_sight.gd")
var failed := 0
var max_gap := 0.
var min_flex := 180.
var max_flex := 0.
var min_floor := INF
var max_floor := -INF
var max_twist := Vector3.ZERO
var max_swing := Vector3.ZERO

func _initialize():
	call_deferred("run")

func check(ok: bool, label: String):
	if not ok:
		failed += 1
		if failed <= 8:
			push_error(label)

func platform(x: float, y: float, layer: int):
	var slab := StaticBody3D.new()
	slab.collision_layer = layer
	slab.collision_mask = 0
	var col := CollisionShape3D.new()
	col.shape = BoxShape3D.new()
	col.shape.size = Vector3(40,.5,110)
	col.position = Vector3(x,y-.25,0)
	slab.add_child(col)
	root.add_child(slab)

func lowest(body: RigidBody3D) -> float:
	var y := INF
	for node in body.get_children():
		var capsule: CapsuleShape3D = node.shape
		var extent := capsule.radius+absf(node.global_basis.y.y)*(.5*capsule.height-capsule.radius)
		y = minf(y,node.global_position.y-extent)
	return y

func inspect_cone(rig: Rig, parts: Array, i: int):
	var kind := 0 if i==1 else (1 if i==2 or i==6 else 2)
	var scale := Basis.from_scale(Vector3(rig.npc.wide,rig.npc.tall,rig.npc.wide))
	var start: Vector3 = (scale*(parts[i][1]-parts[i][0])).normalized()
	var sign_x := -1. if i<6 else 1.
	var ref := start if i==1 else Vector3(sign_x*(.61 if kind==1 else .23),-1.,-.26).normalized()
	var rot := (scale*rig.corrections[i].basis).orthonormalized().get_rotation_quaternion()
	var relative := rot*Quaternion(ref,start)
	var swing := rad_to_deg(ref.angle_to(relative*ref))
	var axial := Vector3(relative.x,relative.y,relative.z).dot(ref)
	var twist := rad_to_deg(2.*atan2(absf(axial),absf(relative.w)))
	max_twist[kind] = maxf(max_twist[kind],twist)
	max_swing[kind] = maxf(max_swing[kind],swing)
	var cone: ConeTwistJoint3D = rig.joints[i-1]
	check(swing<=rad_to_deg(cone.swing_span)+.1,"Swing %d: %.2f"%[i,swing])
	check(twist<=rad_to_deg(cone.twist_span)+.1,"Twist %d: %.2f"%[i,twist])

func inspect_pose(rig: Rig, parts: Array, final: bool):
	var root_pose: Transform3D = rig.npc.rest_pose
	var floor_gap := INF
	for i in rig.bodies.size():
		var body := rig.bodies[i]
		check(body.global_position.is_finite() and body.global_position.y<6.,"Runaway constraint")
		var delta := rig.corrections[i]
		check(absf(delta.basis.determinant()-1.)<.002,"Scale changed")
		if final:
			check(body.freeze and body.sleeping,"Unstable rest")
			floor_gap = minf(floor_gap,lowest(body)-rig.npc.floor_y)
		if i==0:
			continue
		var parent := rig.corrections[Rig.PARENT[i]]
		var pivot: Vector3 = parts[i][0]
		max_gap = maxf(max_gap,(parent*pivot).distance_to(delta*pivot))
		if rig.age>=.15 and rig.joints[i-1] is ConeTwistJoint3D:
			inspect_cone(rig,parts,i)
		if rig.age>=.15 and i in Rig.HINGES:
			var upper := (root_pose*parent*parts[i-1][0] as Vector3).direction_to(root_pose*parent*pivot)
			var lower := (root_pose*delta*pivot).direction_to(root_pose*delta*parts[i][1])
			var axis := (root_pose.basis*parent.basis).x.slide(upper).normalized()
			if i==5 or i==9:
				axis = -axis
			var angle := rad_to_deg(upper.signed_angle_to(lower.slide(axis).normalized(),axis))
			min_flex = minf(min_flex,angle)
			max_flex = maxf(max_flex,angle)
			check(angle>=-.1 and angle<=(121.1 if i==5 or i==9 else 132.1),"Flexion %s: %.2f"%[i,angle])
	if final:
		min_floor = minf(min_floor,floor_gap)
		max_floor = maxf(max_floor,floor_gap)
		check(absf(floor_gap)<.025,"Floor gap %.4f"%floor_gap)

func handoff(crowd, sight, player, image, ticks: int):
	var n := {"serial":0,"type":11,"stride_phase":.993,"gait":Color(.25,1.,.5,0.),
		"tall":1.08,"wide":.95,"render_pos":Vector2.ZERO,"yaw":1.1,"floor_y":0.,"contacts":[]}
	crowd.defeated.erase(n.serial)
	check(crowd.receive_hit(n,1,1,Vector3.FORWARD,Vector3.UP).defeated_now,"Start fall")
	for i in ticks:
		if crowd._step_fall(n,1./60.):
			break
	check(n.has("fall_sim")==(ticks==10),"Check mid-fall and settled transitions")
	check(absf(n.landing_pose.basis.y.length()-n.tall)<.0001,"Compressed trunk")
	var expected: Array = n.landing_local
	var pose: Transform3D = n.landing_pose
	var rig := Rig.new()
	root.add_child(rig)
	rig.reserve(player)
	rig.build(n,sight,pose,true)
	rig.kick(Vector3(1,2,1),Vector3.ZERO,Vector3.ZERO,false)
	rig.sync(image,0.)
	for i in 10:
		var actual: Transform3D = n.rest_pose*rig.corrections[i]
		var target: Transform3D = pose*expected[i]
		check(actual.origin.distance_to(target.origin)<.001 and actual.basis.y.distance_to(target.basis.y)<.001,"Pose jump")
	rig.free()

func run():
	seed(179)
	var c := Crowd.new()
	c.shared_material = Crowd.material(true)
	c.frame_count = 64
	var sight := Sight.new(c)
	var player := CharacterBody3D.new()
	root.add_child(player)
	platform(-20,0.,1)
	platform(20,.1455,8)
	var image := Image.create(31,40,false,Image.FORMAT_RGBAF)
	c.landing = Crowd.Landing.new(sight,image)
	var rigs: Array[Rig] = []
	var samples := []
	for i in 40:
		var n := {"serial":i,"type":i,"stride_phase":fposmod(.073*i,1.),"gait":Color(.25,1.,.5,0.),
			"tall":.92+.044*(i%5),"wide":.95+.045*(i%4),"render_pos":Vector2(i%8-3.5,floori(i/8.)-2)*10.,
			"yaw":i*.47,"floor_y":0. if i%8<4 else .1455}
		n.fall_phase = n.stride_phase
		var rig := Rig.new()
		root.add_child(rig)
		rig.reserve(player)
		rig.build(n,sight,sight._transform(n),i%2==0)
		rigs.append(rig)
		var parts := Rig.landmarks(sight,n,Transform3D.IDENTITY)
		samples.append(parts)
		for leg in [4,8]:
			check(parts[leg][0].y>.75 and parts[leg][1].y>.33 and parts[leg+1][1].y<.28,"Hip, knee, ankle order")
		rig.kick(Vector3(0,1.2+(i%3)*.7,-1.7-i%4*.5),Vector3.ZERO,Vector3.ZERO,false)
		rig.sync(image,0.)
		for delta in rig.corrections:
			check(delta.origin.length()<.001,"Discontinuous initial pose")
	for tick in 300:
		await physics_frame
		for i in rigs.size():
			var rig := rigs[i]
			if not rig.bodies[0].freeze:
				rig.sync(image,1./60.)
				if tick%6==0:
					inspect_pose(rig,samples[i],false)
	var snapshot := PackedVector3Array()
	for i in rigs.size():
		inspect_pose(rigs[i],samples[i],true)
		for b in rigs[i].bodies:
			snapshot.append(b.global_position)
	for tick in 30:
		await physics_frame
	for i in rigs.size():
		for j in 10:
			check(snapshot[10*i+j].distance_to(rigs[i].bodies[j].global_position)<.0001,"Rest drift")
	check(max_gap<.001,"Separated joint anchors")
	for ticks in [10,110]:
		handoff(c,sight,player,image,ticks)
	c.free()
	print("Neck / shoulder / hip after transition, max swing ",max_swing," twist ",max_twist)
	print("40 rigs / 400 bodies. Anchor gap ",max_gap," floor ",min_floor,"..",max_floor," flexion ",min_flex,"..",max_flex," errors ",failed)
	quit(1 if failed else 0)
