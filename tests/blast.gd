extends SceneTree
var errors := 0
func _initialize():
	call_deferred("run")

func check(ok: bool, label: String):
	if not ok:
		errors += 1
		push_error(label)

func run():
	var gpu := DisplayServer.get_name()!="headless"
	var capture := OS.get_cmdline_user_args().has("capture")
	seed(315)
	Engine.max_fps = 0
	if gpu:
		root.size = Vector2i(1920,1080)
	var city = load("res://city.tscn").instantiate()
	city.crowd_route_seed = 1020
	city.graphics.desktop_start = 2
	city.graphics.config_path = "user://test-shooter-no-config.cfg"
	root.add_child(city)
	city.graphics.desktop_auto = false
	city.apply_quality(2)
	var crowd = city.get_node("Peatones")
	var a = city.get_node("Accion")
	var player = city.get_node("Explorador")
	player.set_physics_process(false)
	player.position = Vector3(0,0,15)
	player.rotation.y = 0.
	player.head.rotation.x = -.054
	player.locked = true
	a._control_changed(true)
	city.get_node("Pausa").update_state(true)
	a.select_tool(2)
	a.set_physics_process(false)
	var gun = a.launcher
	var blast = gun.blast
	await physics_frame
	print(RenderingServer.get_video_adapter_name()," ",root.size," ",root.scaling_3d_scale," ",city.graphics.level)
	if not gpu:
		for i in 36:
			blast.reserve()
		for tick in 80:
			await physics_frame
		crowd.set_physics_process(false)
		for n in crowd.walkers:
			n.render_pos = Vector2(72,72)
			n.floor_y = 0.
		for count in [5,15,32]:
			var center := Vector3(0,0,float(count-15)*2.)
			var start: int = a.total
			for i in count:
				crowd.walkers[start+i].render_pos = Vector2(i%6-2.,center.z+floori(i/6.)-2.)
			blast.detonate(center,Vector3.UP,{})
			check(a.total==start+count,"count %s got %s"%[count,a.total])
			if count==5:
				blast.detonate(center,Vector3.UP,{})
				check(a.total==start+count,"second")
		var wall := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = Vector3(4,4,.2)
		wall.add_child(shape)
		city.add_child(wall)
		wall.position = Vector3(0,1,10)
		await physics_frame
		await physics_frame
		var from := Vector3(0,1,12)
		var pose := Transform3D(Basis.IDENTITY,Vector3(0,0,8))
		check(blast.exposure(from,pose)==0,"cover")
		check(absf(blast.trace(from,pose.origin+Vector3.UP).position.z-10.1)<.01,"wall")
		wall.position.y = -1.
		await physics_frame
		await physics_frame
		var partial: float = blast.exposure(from,pose)
		check(partial>0 and partial<1,"partial")
		var live = crowd.walkers[52]
		live.render_pos = Vector2(0,8)
		wall.position.y = 1.
		await physics_frame
		await physics_frame
		blast.detonate(from,Vector3.UP,{})
		check(live.hp==100 and live.has("panic"),"building cover")
		var exposed = crowd.walkers[53]
		exposed.render_pos = Vector2(0,25)
		blast.detonate(from,Vector3.UP,{})
		check(exposed.hp>0 and exposed.hp<100 and exposed.trip>.9,"survivor")
		var victim = crowd.walkers[54]
		victim.render_pos = Vector2(0,11.4)
		var direct: Dictionary = blast.trace(from,Vector3(0,1,10.))
		check(direct.get("npc",{}).get("serial",-1)==54,"short hit")
		var blood = a.blood
		check(not blood.following.has(0) and blood.trails[1].amount==40,"radial spray stays at High density")
		# The action loop is paused in this test. Drain earlier droplets.
		blood.tick(2.,a.marks)
		blast.detonate(direct.position,direct.normal,victim)
		check(crowd.defeated.has(54),"direct kill")
		var spray: CPUParticles3D = blood.trails[0]
		check(spray.amount==200 and blood.following.has(0),"direct spray density")
		check(spray.lifetime*(1.-spray.explosiveness)>.5,"direct spray lasts beyond flash")
		check(blood.flying.size()>=10 and blood.flying.size()<=blood.STREAMS[blood.quality],"bounded entry splash")
		for drop in blood.flying.slice(0,10):
			check(drop.mesh.global_position.is_equal_approx(direct.position) and drop.radius>=.52,"entry splash origin and size")
		var full = blast.rigs[54]
		check(full.cuts==1022 and full.bodies.size()==10,"direct separation")
		var masks := {}
		for rig in blast.rigs.values():
			masks[rig.cuts] = true
			for i in range(1,10):
				check(is_instance_valid(rig.joints[i-1])==((rig.cuts & (1<<i))==0),"joint mask")
		check(masks.size()>3,"varied partial separation")
		print("kills ",a.total," masks ",masks.size()," errors ",errors)
		for i in 420:
			await physics_frame
			blast.update(1./60.)
			if i==25:
				var flying := 0
				for rig in blast.rigs.values():
					if rig.bodies[0].global_position.y>1.6:
						flying += 1
				print("flying ",flying," sample ",blast.rigs[0].bodies[0].global_position)
				check(flying>25,"physical launch")
		print("moving ",blast.moving.size()," sounds ",gun.fx.sound_count)
		print("rest pools ",a.blood.settled_count)
		check(a.blood.settled_count>0,"resting stain")
		check(gun.fx.sound_count>0,"real contact audio")
		# Isolate a previously detached part outside its torso's shock radius.
		var detached: RigidBody3D = full.bodies[3]
		var trunk: RigidBody3D = full.bodies[0]
		var before: int = a.total
		var remote := Vector3(0,1.2,62 if trunk.position.z<0 else -62)
		detached.global_position = remote
		detached.freeze = true
		trunk.freeze = true
		full.sync(blast.image,0.)
		await physics_frame
		await physics_frame
		var shot: Dictionary = blast.trace(remote+Vector3.BACK,remote)
		check(shot.get("part",-1)==3 and shot.get("npc",{}).get("serial",-1)==54,"missile hits loose segment")
		blast.detonate(remote,Vector3.UP,full.npc,3)
		check(trunk.freeze and not detached.freeze and detached.linear_velocity.length()>1.,"independent wake")
		check(a.total==before,"detached hit no score")
		var resting = blast.rigs[0]
		var old: int = a.total
		var pos: Vector3 = resting.bodies[0].global_position
		blast.detonate(pos,Vector3.UP,resting.npc)
		check(not resting.bodies[0].freeze and resting.bodies[0].linear_velocity.length()>2.,"reactivation")
		check(a.total==old,"duplicate KO")
		for rig in blast.rigs.values():
			for body in rig.bodies:
				check(body.global_position.is_finite() and body.global_position.y>-.3,"floor %s %s"%[rig.npc.serial,body.position])
		a._control_changed(false)
		city.queue_free()
		await process_frame
		# Dummy audio drains on wall time even under --fixed-fps.
		var deadline := Time.get_ticks_msec()+220
		while Time.get_ticks_msec()<deadline:
			await process_frame
		quit(errors)
		return
	for i in 120:
		gun.advance(1./60.)
		await process_frame
	crowd.set_physics_process(false)
	for i in 32:
		var n = crowd.walkers[i]
		n.render_pos = Vector2(i%6-2.,floori(i/6.)-2.)
		n.floor_y = 0.
	for n in crowd.walkers:
		if n.serial>=32 and n.render_pos.length()<19:
			n.render_pos = Vector2(30,30)
	crowd.in_range.assign(crowd.walkers.slice(0,32))
	crowd.dirty = true
	a.set_physics_process(true)
	a._launch_pulse()
	var frames := []
	var last := Time.get_ticks_usec()
	var start := last
	var fired := 1
	var peak := 0.
	var snapped := 0
	while Time.get_ticks_usec()-start<10000000:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		frames.append((now-last)*.001)
		last = now
		peak = maxf(peak,Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000.)
		if capture and snapped<5 and ((snapped==0 and gun.active) or (not gun.active and gun.fx.age>[0.,.14,.38,.86,3.7][snapped])):
			if not gun.active:
				print("pose ",blast.rigs[0].bodies[0].global_position," age ",gun.fx.age)
			root.get_texture().get_image().save_png(OS.get_environment("TEMP")+"/cazshot%d.png"%snapped)
			snapped += 1
		if not capture and now-start>fired*1800000:
			player.head.rotation.x = -.118
			print("shot ",fired," MB ",OS.get_static_memory_usage()/1048576.," rigs ",blast.rigs.size())
			a._launch_pulse()
			fired += 1
		if not gun.active:
			crowd.set_physics_process(true)

	print("FPS ",frames.size()*1000./frames.reduce(func(x,y): return x+y)," VRAM ",Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.)
	frames.sort()
	print("frames ",frames.size()," p95 ",frames[int(frames.size()*.95)]," max ",frames.back()," physics ",peak," MB ",OS.get_static_memory_usage()/1048576.," shots ",a.shots," total ",a.total," moving ",blast.moving.size())
	a._control_changed(false)
	await create_timer(.2).timeout
	quit(errors)
