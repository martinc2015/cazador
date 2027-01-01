extends Node3D
# Pane planes only participate in weapon sweeps. Opaque backing geometry
# stays in the physics world even when the last piece of glazing is gone.
const CELL := 6.
const WAVE := 10.
var cells := {}
var poses: Array[Transform3D] = []
var damage := {}
var state: Image
var atlas: ImageTexture
var dirty := false
var shards := preload("res://shooter/glass_fx.gd").new()

func setup():
	add_child(shards)
	set_process(false)

func grid(p: Vector3) -> Vector3i:
	return Vector3i((p/CELL).floor())

func register(tf: Transform3D, style: Color) -> Color:
	var k := grid(tf.origin)
	if not cells.has(k):
		cells[k] = []
	var id := poses.size()
	cells[k].append(id)
	poses.append(tf)
	# Two normalized bytes are portable across Compatibility and Forward+.
	return Color(style.r,(style.g*3.+style.b*2.)/5.,(id%256)/255.,(id>>8)/255.)

func finish(material: ShaderMaterial):
	assert(poses.size()<=65536)
	var rows := maxi(1,ceili(poses.size()/256.))
	state = Image.create_empty(512,rows,false,Image.FORMAT_RGBA8)
	atlas = ImageTexture.create_from_image(state)
	material.set_shader_parameter("fractures",atlas)
	shards.prepare()

func _process(_dt):
	if dirty:
		atlas.update(state)
		dirty = false
	set_process(false)

func nearby(a: Vector3,b: Vector3,margin: float) -> Array:
	var lo := grid(a.min(b)-Vector3.ONE*margin)
	var hi := grid(a.max(b)+Vector3.ONE*margin)
	var ids := []
	for x in range(lo.x,hi.x+1):
		for y in range(lo.y,hi.y+1):
			for z in range(lo.z,hi.z+1):
				var key := Vector3i(x,y,z)
				if cells.has(key):
					ids.append_array(cells[key])
	return ids

# UV origin at bottom left. Keep thresholds and shape in glazing.gdshader.
func frame(uv: Vector2, shop: bool) -> bool:
	return absf(uv.x-.5)>.46 or absf(uv.y-.5)>.455 or absf(uv.y-.77)<.013 or absf(uv.x-(.65 if shop else .5))<.011

func opening(id: int,uv: Vector2) -> bool:
	if not damage.has(id):
		return false
	var d: Dictionary = damage[id]
	if d.stage>=3:
		return true
	for i in d.stage:
		var v: Vector2 = uv-d.points[i]
		var a := v.angle()
		var edge := 1.+.17*sin(7.*a+id%13)+.12*sin(11.*a)
		if v.length() < edge*(.034 if d.stage==1 else .137):
			return true
	return false

func trace(a: Vector3,b: Vector3,wall: Dictionary) -> Dictionary:
	var end: Vector3 = wall.get("position",b)
	var best := a.distance_squared_to(end)
	var hit := wall
	for id in nearby(a,end,2.6):
		var t := poses[id]
		var normal := t.basis.z
		var speed := normal.dot(b-a)
		if speed>=-.000001:
			continue
		var u := normal.dot(t.origin-a)/speed
		if u<0. or u>1.:
			continue
		var point := a.lerp(b,u)
		var distance := a.distance_squared_to(point)
		if distance>=best:
			continue
		var local := t.affine_inverse()*point
		var uv := Vector2(local.x,local.y)+Vector2.ONE*.5
		if uv.x<0. or uv.y<0. or uv.x>1. or uv.y>1.:
			continue
		if frame(uv,t.origin.y<3.):
			hit = {"position":point,"normal":normal,"frame":id}
		elif not opening(id,uv):
			hit = {"position":point,"normal":normal,"pane":id,"uv":uv}
		else:
			continue
		best = distance
	if hit.has("pane") or hit.has("frame"):
		var cover := PhysicsRayQueryParameters3D.create(a,hit.position,32)
		var barrier := get_world_3d().direct_space_state.intersect_ray(cover)
		if barrier:
			return barrier
	return hit

func strike(hit: Dictionary):
	if hit.has("pane"):
		break_pane(hit.pane,hit.uv,1,false)

func break_pane(id: int,uv: Vector2,amount: int,blast: bool,pressure := Vector3.ZERO):
	var d: Dictionary = damage.get(id,{"stage":0,"points":[Vector2.ZERO,Vector2.ZERO]})
	if d.stage==3:
		return
	# Quantize once for exact agreement with the GPU damage map.
	uv = (uv.clamp(Vector2.ZERO,Vector2.ONE)*255.).round()/255.
	for i in range(d.stage,mini(2,d.stage+amount)):
		d.points[i] = uv
	d.stage = mini(3,d.stage+amount)
	damage[id] = d
	var x := (id%256)*2
	var y := id>>8
	state.set_pixel(x,y,Color(d.points[0].x,d.points[0].y,d.points[1].x,d.points[1].y))
	state.set_pixel(x+1,y,Color(d.stage/3.,0.,0.,1.))
	dirty = true
	set_process(true)
	shards.burst(poses[id],uv,d.stage,blast,pressure)

func wave(at: Vector3,normal: Vector3,direct: Dictionary):
	var source := at+normal*.045
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(source,source,11|32)
	var count := 0
	if direct.has("pane"):
		break_pane(direct.pane,direct.uv,3,true)
		count += 1
	var candidates := nearby(at,at,WAVE)
	# Allocate close-range details first, independently of the affected count.
	candidates.sort_custom(func(a,b): return at.distance_squared_to(poses[a].origin)<at.distance_squared_to(poses[b].origin))
	for id in candidates:
		var t := poses[id]
		var delta := source-t.origin
		var distance := delta.length()
		if distance>WAVE or delta.dot(t.basis.z)<-.2 or (damage.has(id) and damage[id].stage==3):
			continue
		# Sample outside the glass. A blast along the same facade still
		# carries pressure sideways. Back-facing windows stay shielded.
		query.to = t.origin+t.basis.z*.03
		if not space.intersect_ray(query).is_empty():
			continue
		var reach := distance/(.76+.24*maxf(0.,delta.normalized().dot(t.basis.z)))
		if reach>WAVE:
			continue
		var uv := Vector2(.24+.51*fposmod(id*.618,1.),.31+.33*fposmod(id*.427,1.))
		var push := -delta.normalized().slide(t.basis.z)*(1.-reach/WAVE)
		break_pane(id,uv,3 if reach<5.6 else (2 if reach<7.6 else 1),true,push)
		count += 1
	if count>1:
		shards.cascade(at,count)
	return count
