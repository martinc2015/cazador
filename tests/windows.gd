extends SceneTree
var errors := 0
func _initialize():
	call_deferred("run")

func check(ok: bool,label: String):
	if not ok:
		errors += 1
		push_error(label)

func snap(label):
	if DisplayServer.get_name()=="headless":
		return
	for i in 3:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.godot/pane-"+label+".png")

func run():
	var city = load("res://city.tscn").instantiate()
	city.crowd_route_seed = 1020
	city.graphics.config_path = "user://glass-no-settings.cfg"
	root.add_child(city)
	city.graphics.desktop_auto = false
	city.apply_quality(2)
	var a = city.get_node("Accion")
	var gun = a.launcher
	var w = a.windows
	var fx = w.shards
	var player = city.player
	player.set_physics_process(false)
	player.locked = true
	city.get_node("Pausa").update_state(true)
	a.set_physics_process(false)
	await physics_frame
	await physics_frame
	var id := -1
	var best := INF
	for i in w.poses.size():
		var pose: Transform3D = w.poses[i]
		var d := pose.origin.distance_to(Vector3(7,5,21))
		if d<best and is_equal_approx(pose.origin.y,5.18) and pose.basis.z.x<-.99:
			var front := pose*Vector3(-.19,0.,0.)
			if not city.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(front+pose.basis.z*3.,front,32)).is_empty():
				continue
			id = i
			best = d
	var t: Transform3D = w.poses[id]
	var n := t.basis.z
	var at := t*Vector3(-.19,.08,0.)
	print("panes ",w.poses.size()," target ",id," ",t)
	var start := at+n*3.
	player.global_position = start
	player.camera.global_position = start
	player.camera.look_at(at)
	var ray := PhysicsRayQueryParameters3D.create(start,at-n*2.,3)
	ray.exclude = [player.get_rid()]
	var wall: Dictionary = city.get_world_3d().direct_space_state.intersect_ray(ray)
	check(not wall.is_empty() and (wall.position-at).dot(n)<-.01,"backing wall")
	var direct: Dictionary = gun.blast.trace(start,at-n*2.)
	check(direct.get("pane",-1)==id and direct.position.distance_to(at)<.001,"nearest pane")
	await snap("whole")
	a.shoot()
	check(w.damage.has(id) and w.damage[id].stage==1,"single shot")
	check(not w.trace(start,ray.to,wall).has("pane"),"perforation")
	await snap("cracked")
	for offset in [.155,.315]:
		player.camera.look_at(t*Vector3(offset,-.21,0.))
		a.shoot()
	check(w.damage.has(id) and w.damage[id].stage==3,"progressive collapse")
	check(w.trace(start,ray.to,wall)==wall,"backing wall through destroyed pane")
	var bar := t.origin
	check(w.trace(bar+n,bar-n,{}).has("frame"),"mullion remains")
	await snap("open")
	var next := -1
	for i in w.nearby(at,at,5.):
		if w.poses[i].origin.distance_to(t.origin+Vector3.UP*2.55)<.04:
			next = i
			break
	check(next>=0,"upper floor")
	var upper: Transform3D = w.poses[next]
	var high := upper*Vector3(-.18,-.11,0.)
	var block := StaticBody3D.new()
	var box := CollisionShape3D.new()
	box.shape = BoxShape3D.new()
	box.shape.size = Vector3(.12,2.,3.)
	block.position = upper.origin+n*.88
	block.add_child(box)
	city.add_child(block)
	await physics_frame
	await physics_frame
	var count: int = w.wave(upper.origin+n*2.,n,{})
	check(count>1 and not w.damage.has(next),"obstructed wave")
	block.queue_free()
	await physics_frame
	await physics_frame
	player.camera.look_at(high)
	var impact: Dictionary = gun.blast.trace(high+n*1.5,high-n)
	check(impact.get("pane",-1)==next,"upper rocket")
	var before: int = w.damage.size()
	gun.active = true
	gun.direction = -n
	gun.rocket.global_position = high+n*1.5
	gun._fly(2.)
	var hits: int = w.damage.size()-before
	check(not gun.active,"rocket must detonate on pane")
	check(w.damage.has(next) and w.damage[next].stage==3 and hits>0,"direct and adjacent")
	await snap("burst")
	print("additional ",hits," broken ",w.damage.size()," bodies ",fx.active.size())
	for tick in 240:
		await physics_frame
		gun.advance(1./60.)
	check(fx.landings>0,"contacts")
	check(fx.voices.size()<=8 and fx.active.size()<=76,"budgets")
	var awake := 0
	for item in fx.active:
		awake += int(not item.body.sleeping)
		check(item.body.position.y>-.04,"pavement")
	print("landings ",fx.landings," awake ",awake)
	check(awake<5,"settling")
	check(w.opening(id,Vector2(.31,.58)),"persistent")
	for piece in fx.active:
		piece.age = 50.
	await physics_frame
	await physics_frame
	check(not fx.pool.is_empty() and w.damage[id].stage==3,"recycling keeps damage")
	var free: int = fx.pool.size()
	fx.burst(t,Vector2(.3,.35),2,false)
	check(fx.pool.size()<free,"reuse")
	a._control_changed(false)
	city.queue_free()
	await process_frame
	var deadline := Time.get_ticks_msec()+250
	while Time.get_ticks_msec()<deadline:
		await process_frame
	print("GLASS errors ",errors)
	quit(errors)
