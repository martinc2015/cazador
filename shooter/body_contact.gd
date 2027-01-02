extends RefCounted
# Observe solver reports. Never apply forces or change velocities.
var prior := PackedVector3Array()
var peak := 0.
var delay := 0.
var drag_delay := 0.
var support := {}
var events := 0

func launch(parts: Array):
	prior.resize(parts.size())
	for i in parts.size():
		prior[i] = parts[i].linear_velocity
	peak = parts[0].global_position.y
	support.clear()
	delay = .045
	drag_delay = .18

static func surface(other: Object, n: Vector3, at: Vector3) -> String:
	if other is RigidBody3D:
		return "body"
	if other and other.has_meta("foley"):
		return other.get_meta("foley")
	if other is StaticBody3D and other.collision_layer==2:
		return "prop" if at.y<1.3 else "wall"
	if n.y<.55:
		return "wall"
	return "road" if at.y<.06 else "concrete"

func read(parts: Array, dt: float) -> Dictionary:
	if dt<=0.:
		return {}
	delay -= dt
	drag_delay -= dt
	var y: float = parts[0].global_position.y
	peak = maxf(peak,y)
	var best := {}
	var max_energy := 0.
	var slide := {}
	support.clear()
	for i in parts.size():
		var b: RigidBody3D = parts[i]
		if b.freeze:
			continue
		var before := prior[i]
		prior[i] = b.linear_velocity
		# A slow distal segment cannot pass the onset threshold. Only
		# trunk and thighs also need support and sliding reports.
		if i!=0 and i!=4 and i!=8 and (delay>0. or before.length_squared()<2.1):
			continue
		if before.distance_squared_to(b.linear_velocity)<.15 and b.global_position.y>1.9 and before.length_squared()>4.:
			continue
		var state := PhysicsServer3D.body_get_direct_state(b.get_rid())
		if not state:
			continue
		for k in state.get_contact_count():
			var normal := state.get_contact_local_normal(k)
			var at := state.get_contact_collider_position(k)
			var other := state.get_contact_collider_object(k)
			var rel := before-state.get_contact_collider_velocity_at_position(k)
			var tangent := rel.slide(normal)
			var speed := -rel.dot(normal)
			var mass := b.mass
			if other is RigidBody3D:
				if b.get_instance_id()>other.get_instance_id():
					continue
				mass = mass*other.mass/(mass+other.mass)
			elif normal.y>.6 and (i==0 or i==4 or i==8) and support.is_empty():
				support.part = i
				support.at = at
				support.normal = normal
				support.kind = surface(other,normal,at)
				if drag_delay<=0 and tangent.length_squared()>1.8:
					slide = {"at":at,"normal":normal,"v":tangent,"part":i,"kind":"drag","energy":mass*tangent.length_squared()*.2}
			if delay>0 or speed<1.45:
				continue
			var energy := .5*mass*speed*speed
			if energy<8. or energy<=max_energy:
				continue
			max_energy = energy
			best = {"at":at,"normal":normal,"v":rel,"part":i,"kind":surface(other,normal,at),"energy":energy,"height":peak-y,
				"air_pair":other is RigidBody3D and not other.freeze and not other.sleeping}
	if not best.is_empty():
		events += 1
		delay = .115 if best.part==0 else .085
		drag_delay = .135
		peak = y
		return best
	if not slide.is_empty():
		drag_delay = .245
	return slide
