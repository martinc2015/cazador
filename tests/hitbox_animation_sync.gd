extends SceneTree
## Compare CPU bone sampling with the palette rows used by the renderer.
## Includes the last-to-first interpolation, frozen poses, reactions and legacy rigs.
const Crowd = preload("res://crowd.gd")
const Sight = preload("res://pedestrian_sight.gd")
var failures := 0
var samples := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		if failures <= 5:
			push_error(message)

func transform_at(image: Image, profile: int, frame: int, bone: int, count: int) -> Transform3D:
	var row := profile*count+frame
	var x := image.get_pixel(bone*3,row)
	var y := image.get_pixel(bone*3+1,row)
	var z := image.get_pixel(bone*3+2,row)
	return Transform3D(Basis(Vector3(x.r,y.r,z.r),Vector3(x.g,y.g,z.g),Vector3(x.b,y.b,z.b)),Vector3(x.a,y.a,z.a))

func expected_pose(image: Image, profile: int, phase: float, bone: int, point: Vector3, count: int, posture: float) -> Vector3:
	var sample := phase*count
	var first := floori(sample)
	var a := transform_at(image,profile,first,bone,count)*point
	var b := transform_at(image,profile,(first+1)%count,bone,count)*point
	var posed := a.lerp(b,sample-first)*Vector3(-1,1,-1)
	posed.z += posture*.062*maxf(0.,posed.y-.92)
	# The legacy path remains numerically identical; 64 samples use a full turn.
	var angle := sample*.19635 if count == 32 else phase*TAU
	posed.x += posture*.018*sin(angle)*smoothstep(.15,1.3,posed.y)
	return posed

func run() -> void:
	for count in [32,64]:
		var crowd := Crowd.new()
		crowd.frame_count = count
		crowd.walk_time = .37
		crowd.shared_material = Crowd.material()
		crowd.shared_material.set_shader_parameter("walk_frames",count)
		var path := "res://shooter/people/walk.res" if count == 64 else "res://assets/peatones/walk.res"
		crowd.shared_material.set_shader_parameter("walk",load(path))
		var image: Image = crowd.shared_material.get_shader_parameter("walk").get_image()
		var profiles := 40 if count == 64 else 20
		check(image.get_height() == profiles*count,"Palette dimensions agree with rig configuration")
		var sight := Sight.new(crowd)
		var worst := 0.0
		for profile in profiles:
			for phase in [0.,.03125,.125,.25,.5,.75,.9765625,.9921875,.999999]:
				for state in ["running","accumulated","frozen","reaction"]:
					var npc := {"type":profile,"gait":Color(fposmod(phase-.37*.9,1.),.9,.12,0.)}
					if state == "accumulated":
						npc.stride_phase = phase
					elif state == "frozen":
						# Include a packed hit code above the fractional frozen phase.
						npc.gait = Color(.2,-1.-phase-6.,.12,0.)
					elif state == "reaction":
						npc.stride_phase = .42
						npc.reaction = {}
						npc.reaction_phase = phase
					for bone in 15:
						for point in [Vector3(.11,.05,.18),Vector3(.08,1.3,.05)]:
							var expected := expected_pose(image,profile,phase,bone,point,count,float(npc.gait.b)-.5)
							var actual: Vector3 = sight._pose(npc,bone,point)
							var error := expected.distance_to(actual)
							worst = maxf(worst,error)
							samples += 1
							check(error < .000002,"Bone pose disagrees: frames=%d profile=%d phase=%f state=%s bone=%d error=%f" % [count,profile,phase,state,bone,error])
		print("SYNC frames=",count," profiles=",profiles," max_error_m=",worst)
		crowd.free()
	print("HITBOX ANIMATION SYNC: ","OK" if failures == 0 else "FAIL"," samples=",samples," failures=",failures)
	quit(0 if failures == 0 else 1)
