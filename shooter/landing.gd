extends RefCounted
## Bone rotations for ordinary falls. The existing root simulation still
## controls timing, scenery avoidance, hit tests and the final orientation.
const Rag := preload("res://shooter/ragdoll.gd")
var sight
var image: Image
var dirty := false

func _init(sampler, target: Image):
	sight = sampler
	image = target

# Fit a unit direction to the landing plane without changing limb length.
static func _aim(dir: Vector3, up: Vector3, offset: float, length: float) -> Vector3:
	var h := clampf(offset/length,-.85,.85)
	return dir.slide(up).normalized()*sqrt(1.-h*h)+up*h

# Work in metres, before the root turns. Plan once for the captured stride.
func _plan(n: Dictionary, scale: Transform3D) -> Dictionary:
	var parts := Rag.landmarks(sight,n,scale)
	var targets: Array[Quaternion] = []
	targets.resize(parts.size())
	targets[0] = Quaternion.IDENTITY
	var plan: Dictionary = n.fall_plan
	var up: Vector3 = Basis(n.fall_sim.q_target).inverse()*Vector3.UP
	var support := .124+.034*absf(up.x)
	var side := 1. if plan.side > 0 else -1.
	var variant := float(plan.variant)
	var turn := (.12+.065*variant)*side
	targets[1] = Quaternion(Vector3.UP,turn)*Quaternion(Vector3.RIGHT,.12)
	for i in [2,4,6,8]:
		var arm: bool = i==2 or i==6
		var sign_x := -1. if i<6 else 1.
		var affected := sign_x == -side
		var a: Vector3 = parts[i][0]
		var b: Vector3 = parts[i][1]
		var c: Vector3 = parts[i+1][2 if arm else 1]
		var spread := .36+.13*variant if arm else .06+.025*variant
		var lift := .066 if arm else (.105+.028*variant)
		if affected:
			spread += .19 if arm else .08
			if not arm and (plan.zone == 2 or plan.zone == 4):
				lift += .1
		var upper := a.direction_to(b)
		var axis := Vector3.RIGHT.slide(upper).normalized()
		if not arm:
			axis = -axis
		var lower := b.direction_to(c)
		var flex := upper.signed_angle_to(lower.slide(axis).normalized(),axis)
		var dir := Vector3(sign_x*spread,-1.,0.)
		var aim := _aim(dir,up,lift-support*n.wide-up.dot(a),a.distance_to(b))
		var rotation := Quaternion(upper,aim)
		# Match the palm or heel to the plane in the hinge's bending plane.
		# Allow a small outward roll, never free rotation of the distal bone.
		var target_h := .05 if arm else .072
		var resting := _aim(dir,up,target_h-lift,b.distance_to(c))
		var final_flex := aim.signed_angle_to(resting.slide(rotation*axis).normalized(),rotation*axis)
		if arm:
			final_flex = maxf(.14,final_flex)
			if affected and plan.zone==3:
				rotation = Quaternion(aim,sign_x*.57)*rotation
				final_flex = .85
		else:
			final_flex = clampf(final_flex,.04,1.48)
		targets[i] = rotation
		targets[i+1] = Quaternion(axis,final_flex-flex)
	return {"parts":parts,"targets":targets,"support":support}

func update(n: Dictionary, pose: Transform3D, done: bool):
	var scale := Transform3D(Basis.from_scale(Vector3(n.wide,n.tall,n.wide)),Vector3.ZERO)
	if not n.has("landing_plan"):
		n.landing_plan = _plan(n,scale)
		n.landing_local = []
		n.landing_local.resize(Rag.PARENT.size())
	var plan: Dictionary = n.landing_plan
	var rot := pose.basis.orthonormalized()
	var amount := 1. if done else smoothstep(.02,.98,1.-rot.y.y)
	var bend := 4.*amount*(1.-amount)
	var inverse := scale.affine_inverse()
	var local: Array = n.landing_local
	for i in Rag.PARENT.size():
		var q := Quaternion.IDENTITY.slerp(plan.targets[i],amount)
		if i==4 or i==8:
			q = Quaternion(Vector3.RIGHT,bend*n.fall_plan.buckle*1.35)*q
		elif i==5 or i==9:
			q = Quaternion(Vector3.LEFT,bend*n.fall_plan.buckle*2.4)*q
		var pivot: Vector3 = plan.parts[i][0]
		var delta := inverse*Transform3D(Basis(q),pivot-q*pivot)*scale
		local[i] = local[Rag.PARENT[i]]*delta if i>0 else delta
		Rag.write_part(image,n.serial,i,local[i])
	# A rolled box overestimates chest thickness. Ease down to the actual
	# trunk support and keep the original proportions during knee buckle.
	var normal := rot.inverse()*Vector3.UP
	var excess := .21*absf(normal.x)+.16*absf(normal.z)-float(plan.support)
	pose.origin.y -= maxf(0.,excess)*n.wide*amount
	pose.basis = rot*scale.basis
	n.landing_pose = pose
	if done:
		n.erase("landing_plan")
	dirty = true
