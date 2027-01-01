extends SceneTree
# Silent integration check. Keep the two shots identical except for the crowd.
func _initialize():
	call_deferred("run")

func run():
	seed(315)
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
	await physics_frame
	crowd.set_physics_process(false)
	for n in crowd.walkers:
		n.render_pos = Vector2(72,72)
		n.floor_y = 0.
	var failed := false
	for count in [0,8]:
		for i in count:
			crowd.walkers[i].render_pos = Vector2((1. if i%2 else -1.)*(1.5+floori(i/2.)*.8),0.)
		player.head.rotation.x = -.12
		a.launcher_cooldown = 0.
		a._launch_pulse()
		var firing: bool = a.launch_sound.playing and gun.jet.playing
		var hit := false
		var start: int = gun.fx.sound_count
		var first := -1
		for tick in 250:
			await physics_frame
			gun.advance(1./60.)
			if not gun.active and not hit:
				hit = a.launcher_sound.playing and not gun.jet.playing
				print("impact frame ",tick," at ",a.launcher_sound.global_position)
			if gun.fx.sound_count>start and first<0:
				first = tick
		print("characters=",count," launch=",a.launch_sound.stream.resource_path," flight=",gun.jet.stream.resource_path," blast=",a.launcher_sound.stream.resource_path," voices=",gun.fx.sound_count-start," first_contact_frame=",first," kills=",a.total)
		if not firing or not hit or (count==0 and first>=0) or (count>0 and (first<0 or a.total!=count)):
			failed = true
		a._control_changed(false)
		a._control_changed(true)
	a._control_changed(false)
	city.queue_free()
	var until := Time.get_ticks_msec()+400
	while Time.get_ticks_msec()<until:
		await process_frame
	quit(1 if failed else 0)
