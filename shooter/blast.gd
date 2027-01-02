extends RefCounted

# Gameplay radii in metres. Independent damage / launch speed at each knot.
const CORE := 5.
const LETHAL := 10.
const SHOCK := 16.
const PANIC := 30.
const DAMAGE := [240.,170.,105.,0.]
const SPEED := [17.,13.,8.,1.]
const Rag := preload("res://shooter/ragdoll.gd")
var action
var crowd
var sight
var image: Image
var texture: ImageTexture
var moving := {}
var spare: Array[Node3D] = []
var web = OS.has_feature("web")

func reserve():
	var rig := Rag.new()
	crowd.add_child(rig)
	rig.reserve(action.player)
	spare.append(rig)

var rigs := {}
var query := PhysicsRayQueryParameters3D.new()

func _init(owner):
	action = owner
	crowd = owner.crowd
	sight = owner.sight
	query.exclude = [owner.player.get_rid()]
	image = Image.create(31,maxi(1,crowd.walkers.size()),false,Image.FORMAT_RGBAF)
	texture = ImageTexture.create_from_image(image)
	crowd.landing = preload("res://shooter/landing.gd").new(sight,image)
	for mat in [crowd.shared_material,crowd.far_material]:
		if mat:
			mat.set_shader_parameter("rag_pose",texture)

func ray(a: Vector3,b: Vector3,mask := 11) -> Dictionary:
	query.from = a
	query.to = b
	query.collision_mask = mask
	return crowd.get_world_3d().direct_space_state.intersect_ray(query)

var corridor: Array[Dictionary] = []
var axis := Vector3.ZERO

# Broad phase once per shot. Allow walkers to run across the line during
# the remaining flight, plus a body length and the camera/muzzle offset.
func prepare(eye: Vector3,dir: Vector3):
	axis = dir
	corridor.clear()
	for n in crowd.walkers:
		var center := Vector3(n.render_pos.x,n.floor_y+1.,n.render_pos.y)
		var along := clampf((center-eye).dot(dir),0.,146.)
		if center.distance_to(eye+dir*along)<3.5+along*.16:
			corridor.append(n)

func trace(a: Vector3,b: Vector3) -> Dictionary:
	var hit: Dictionary = action.windows.trace(a,b,ray(a,b,15))
	var end: Vector3 = hit.get("position",b)
	if hit.has("collider") and hit.collider.get_parent() is Rag:
		hit.npc = hit.collider.get_parent().npc
		hit.part = hit.collider.get_parent().bodies.find(hit.collider)
	var dir := a.direction_to(b)
	var nearest := a.distance_to(end)
	for n in (crowd.walkers if axis.is_zero_approx() else corridor):
		if n.has("rag"):
			continue
		var dead: bool = crowd.defeated.has(n.serial)
		var center: Vector3 = crowd.fall_pose_current(n)*Vector3.UP if dead else Vector3(n.render_pos.x,n.floor_y+1.,n.render_pos.y)
		if center.distance_squared_to(Geometry3D.get_closest_point_to_segment(center,a,end))>2.25:
			continue
		var boxes: Array = sight._down_hitboxes() if dead else sight._standing_hitboxes(n)
		if dead:
			var pose: Transform3D = crowd.fall_pose_current(n)
			for box in boxes:
				box[0] = pose*box[0]
				box[1] = pose*box[1]
		for box in boxes:
			var t: float = sight._ray_entry(a,dir,box[0],box[1],box[2]+.035,nearest+.05)
			if t<nearest:
				nearest = t
				hit = {"position":a+dir*t,"normal":-dir,"npc":n}
	return hit

func curve(d: float, values: Array) -> float:
	if d<=CORE:
		return lerpf(values[0],values[1],d/CORE)
	if d<=LETHAL:
		return lerpf(values[1],values[2],(d-CORE)/(LETHAL-CORE))
	return lerpf(values[2],values[3],(d-LETHAL)/(SHOCK-LETHAL))

func exposure(source: Vector3, pose: Transform3D) -> float:
	var amount := 0.
	for y in [.32,1.,1.59]:
		if ray(source,pose*Vector3(0,y,0)).is_empty():
			amount += 1./3.
	return amount

# Detached groups can be outside their owner's blast radius, including when
# the missile strikes one directly. Resolve the closest exposed member once.
func push_detached(rig: Rag,at: Vector3,source: Vector3,hit_group: int):
	var targets := {}
	for i in range(1,rig.bodies.size()):
		var root := rig.group[i]
		if root==0:
			continue
		var pos := rig.bodies[i].global_position
		var distance := at.distance_to(pos)
		if distance>SHOCK or distance>=targets.get(root,INF):
			continue
		if root!=hit_group and not ray(source,pos).is_empty():
			continue
		targets[root] = distance
	for root in targets:
		var dir := at.direction_to(rig.bodies[root].global_position)
		dir.y = maxf(.48,dir.y+.45)
		var v := dir.normalized()*curve(0. if root==hit_group else targets[root],SPEED)
		rig.impulse(root,v,Vector3.ZERO,at)
		if root==hit_group:
			action._spray(at,v,rig.npc.serial)
	if not targets.is_empty():
		rig.contact.launch(rig.bodies)
		moving[rig.npc.serial] = rig

func detonate(at: Vector3,normal: Vector3,direct: Dictionary,part := 0):
	var source := at+normal*.045
	var hit_id: int = direct.get("serial",-1)
	# Give the entry splash first use of the shared droplet budget.
	if hit_id>=0:
		action.blood.project(at,normal*8.5,true)
	var quality: int = action.launcher.fx.quality
	# Budget only inter-body contacts on distant limbs. World collisions,
	# trajectory, profile, damage and number of physical pieces are unchanged.
	var budget: int = [8,12,18,24][quality] if web else [16,28,48,72][quality]
	var near_range: float = [9.,18.,32.,58.][quality]
	var eye: Vector3 = action.player.global_position
	for n in crowd.walkers:
		if n.has("segment_bounds") and n.segment_bounds.grow(SHOCK).has_point(at):
			var existing: Rag = rigs[n.serial]
			var hit_group := existing.group[part] if hit_id==n.serial else -1
			push_detached(existing,at,source,hit_group)
			if hit_group>0:
				hit_id = -1
		if n.render_pos.distance_squared_to(Vector2(at.x,at.z))>pow(PANIC+3.,2.) and hit_id!=n.serial:
			continue
		var dead: bool = crowd.defeated.has(n.serial)
		var pose: Transform3D = crowd.fall_pose_current(n) if dead else sight._transform(n)
		var center := pose*Vector3.UP
		var d := at.distance_to(center)
		var struck: bool = hit_id==n.serial
		if struck:
			d = 0.
		if d>PANIC or (dead and d>SHOCK):
			continue
		var dir := at.direction_to(center)
		var prior: Vector2 = n.get("route_velocity",Vector2.ZERO)
		var power := 1. if struck else (exposure(source,pose) if d<=SHOCK else 0.)
		var dmg := roundi(curve(d,DAMAGE)*power) if power>0 else 0
		if not dead and not struck and not (d<=CORE and power>.99) and dmg<int(n.get("hp",100)):
			n.hp = int(n.get("hp",100))-dmg
			var tangent: Vector2 = n.curve.sample_baked(fposmod(n.travel+.2,n.length))-n.route_pos
			n.escape = 1. if tangent.dot(Vector2(dir.x,dir.z))>=0 else -1.
			n.panic = randf_range(4.,8.)
			n.trip = randf_range(.95,1.48) if dmg>0 else randf_range(.08,.42)+d*.005
			n.trip_start = n.trip
			n.shove = .12 if dmg<1 else .32
			n.blast_offset = Vector2(dir.x,dir.z).normalized()*minf(.6,dmg*.009)
			continue
		if power<=0:
			continue
		var first := not rigs.has(n.serial)
		var rig
		if first:
			var fall: Dictionary = n.get("fall_sim",{})
			var stride_rate := 0.
			if not dead and not n.has("reaction"):
				stride_rate = n.gait.g*prior.length()/maxf(.01,n.speed)
			if not dead and (n.has("reaction") or n.has("panic")):
				pose = crowd._reaction_pose(n) if n.has("reaction") else crowd.panic_pose(n,pose)
			if not dead:
				n.hp = 1
				if crowd.receive_hit(n,1,0,dir,center).defeated_now:
					action.total += 1
			n.erase("fall_sim")
			crowd.active_falls.erase(n.serial)
			n.rest_pose = pose
			n.rag = true
			crowd.defeated[n.serial] = 1.
			if spare.is_empty():
				reserve()
			rig = spare.pop_back()
			var close := center.distance_to(eye)<near_range
			rig.build(n,sight,n.get("landing_pose",pose),close,stride_rate)
			if not fall.is_empty():
				rig.inherit_fall(fall)
			rig.collision.connect(action._body_hit)
			rig.settled.connect(action.blood.rest)
			rigs[n.serial] = rig
		else:
			rig = rigs[n.serial]
		var range_to_eye := center.distance_to(eye)
		var detailed := range_to_eye<near_range and (range_to_eye<9. or moving.size()<budget)
		rig.set_detail(detailed)
		var launch := Vector3(dir.x,0,dir.z)
		if launch.length_squared()<.001:
			launch = Vector3.RIGHT.rotated(Vector3.UP,randf()*TAU)
		launch = launch.normalized().rotated(Vector3.UP,randf_range(-.26,.26))
		launch.y = randf_range(.48,1.04)+dir.y*.29
		var v := launch.normalized()*curve(d,SPEED)*power
		var added: int = rig.kick(v,Vector3(prior.x,0,prior.y) if not dead else Vector3.ZERO,at,struck)
		if added:
			for i in range(1,rig.bodies.size()):
				if added & (1<<i):
					action.blood.project(rig.bodies[i].global_position,rig.bodies[i].linear_velocity)
					break
		moving[n.serial] = rig
		action._spray(center,v,n.serial)
		if not dead or struck:
			action.blood.launch_spray(rig.bodies[part if struck else 0],at if struck else center,struck,normal)
	update(0.)
	action.overlay.queue_redraw()

func update(dt: float):
	if dt>0 and moving.is_empty() and spare.size()<mini(16 if web else 36,crowd.walkers.size()-rigs.size()):
		reserve()
	if moving.is_empty() and not crowd.landing.dirty:
		return
	crowd.landing.dirty = false
	for id in moving.keys():
		if moving[id].sync(image,dt):
			moving.erase(id)
	texture.update(image)
