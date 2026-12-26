extends Node3D
## Visual-only extension. Never register scenery in the path or hit databases.
const Mineral := preload("res://shooter/mineral.res")
const Paint := preload("res://shooter/paving.gdshader")
var center := Vector3.ZERO
var panes := {}
var accents := {}
var trees := {}
var shrubs := {}
var shade := StandardMaterial3D.new()
var glass := ShaderMaterial.new()
var blocks: Array[Rect2] = []
var original_occlusion := false
var original_deband := false
var original_aa := 0
var original_sharpness := 0.
var armed := false

func setup(city) -> void:
	var viewport := get_viewport()
	original_occlusion = viewport.use_occlusion_culling
	original_deband = viewport.use_debanding
	original_aa = viewport.screen_space_aa
	original_sharpness = viewport.texture_mipmap_bias
	armed = true
	shade.vertex_color_use_as_albedo = true
	shade.roughness = .55
	shade.metallic = .19
	glass.shader = preload("res://shooter/glazing.gdshader")
	glass.set_shader_parameter("mineral",Mineral)
	var sky := ShaderMaterial.new()
	sky.shader = preload("res://shooter/sky.gdshader")
	sky.set_shader_parameter("mineral",Mineral)
	var env: Environment = city.environment
	env.sky.sky_material = sky
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 5.
	env.tonemap_exposure = .89
	env.ambient_light_sky_contribution = .72
	env.ambient_light_color = Color("#c3d4ee")
	env.adjustment_contrast = 1.081
	env.adjustment_saturation = 1.01
	env.fog_density = .0019
	env.fog_light_color = Color("#99b0c7")
	env.fog_aerial_perspective = .29
	env.fog_sky_affect = .055
	city.sun.rotation_degrees = Vector3(-37,-164,0)
	city.sun.light_color = Color("#ffdfb5")
	city.sun.light_energy = 2.09
	city.sun.light_angular_distance = .0
	for row in [
		["road","#525255",0,Vector2.ONE,.79], ["walk","#b9b1a4",1,Vector2(1.63,1.63),.78],
		["curb","#b0a899",1,Vector2.ONE,.74], ["steel","#586b73",1,Vector2(.55,.78),.48],
		["concrete","#cabda8",1,Vector2(.43,.71),.75], ["ochre","#b27250",2,Vector2(2.65,6.12),.79],
		["stone","#8a8781",2,Vector2(.92,2.15),.76], ["ground_yellow","#efbb58",3,Vector2.ONE,.6],
		["ground_white","#e6e4cd",3,Vector2.ONE,.6]]:
		var mat := ShaderMaterial.new()
		mat.shader = Paint
		mat.set_shader_parameter("mineral",Mineral)
		mat.set_shader_parameter("base",Color(row[1]))
		mat.set_shader_parameter("kind",row[2])
		mat.set_shader_parameter("courses",row[3])
		mat.set_shader_parameter("gloss",row[4])
		city.mats[row[0]] = mat

func _exit_tree() -> void:
	if armed:
		var viewport := get_viewport()
		viewport.use_occlusion_culling = original_occlusion
		viewport.use_debanding = original_deband
		viewport.screen_space_aa = original_aa
		viewport.texture_mipmap_bias = original_sharpness

func configure(city,level: int,advanced: bool) -> void:
	var env: Environment = city.environment
	var vp := get_viewport()
	var ultra := advanced and level == 3
	vp.use_debanding = advanced and level >= 1
	vp.texture_mipmap_bias = -.14 if level >= 2 else 0.
	vp.use_occlusion_culling = advanced
	env.ambient_light_energy = .49 if level > 0 else .59
	env.ssao_radius = .64
	env.ssao_intensity = 2.15
	env.ssao_light_affect = .27
	env.ssil_enabled = ultra
	env.ssil_intensity = .48
	env.ssr_enabled = ultra
	env.ssr_max_steps = 64
	env.volumetric_fog_enabled = ultra
	env.volumetric_fog_density = .0021
	env.volumetric_fog_length = 84.
	env.volumetric_fog_albedo = Color("#dbd2c5")
	env.volumetric_fog_sky_affect = .16
	env.fog_density = .0011 if ultra else .0019
	env.glow_intensity = .33 if level >= 2 else .15
	env.glow_hdr_threshold = 1.41
	city.sun.shadow_bias = .021
	city.sun.shadow_normal_bias = .9
	city.sun.shadow_blur = 1.26 if level >= 2 else .61
	city.sun.directional_shadow_split_1 = .078
	city.sun.directional_shadow_split_2 = .208
	city.sun.directional_shadow_split_3 = .49
	# Sunlit streets only need a local wash directly below a fixture. Keep
	# contact shadows at the curb without rendering six views of the crowd.
	for lamp in city.lamps:
		lamp.omni_range = 5.1
		lamp.light_energy = .53
		lamp.shadow_enabled = ultra
	city.get_node("Peatones").configure_shooter(blocks,level)

func pane(cell: Vector2i,p: Vector3,size: Vector3,mat: String) -> void:
	var x := size.x < size.z
	var normal := Vector3.RIGHT if x else Vector3.BACK
	if (p-center).dot(normal)<0:
		normal = -normal
	var b := Basis(Vector3.UP,atan2(normal.x,normal.z))
	var width := size.z if x else size.x
	var tf := Transform3D(b.scaled_local(Vector3(width,size.y,1)),p+normal*minf(size.x,size.z)*.5)
	if not panes.has(cell):
		panes[cell] = []
	var seed := fposmod(p.x*11.41+p.y*17.77+p.z*3.117,1.)
	var heat := .5 if mat=="window_warm" else (1. if mat=="window_cool" else .0)
	panes[cell].append([tf,Color(seed,1. if p.y<3. else 0.,heat)])

func box(cell: Vector2i, base: Transform3D,p: Vector3,s: Vector3,c: Color) -> void:
	if not accents.has(cell):
		accents[cell] = []
	accents[cell].append([base*Transform3D(Basis.from_scale(s),p),c.srgb_to_linear()])

func tower(cell: Vector2i,p: Vector3,w: float,d: float,h: float,sx: float,sz: float,typ: int) -> void:
	center = p
	# Convex interior only. The stepped upper floors do not fill the footprint.
	var hull := BoxOccluder3D.new()
	hull.size = Vector3(w-.7,3.84+h*.72,d-.7)
	blocks.append(Rect2(Vector2(p.x-w*.5,p.z-d*.5),Vector2(w,d)).grow(-.18))
	if not OS.has_feature("web"):
		var instance := OccluderInstance3D.new()
		instance.occluder = hull
		instance.position = p+Vector3.UP*hull.size.y*.5
		add_child(instance)
	var dark := Color("#293235")
	var stone := Color("#bfaf93")
	var metal := Color("#737675")
	var paint: Color = [Color("#206266"),Color("#723b31"),Color("#304452"),Color("#243e37")][typ]
	for face in 2:
		var normal := Vector3(0,0,sz) if face == 0 else Vector3(sx,0,0)
		var length := w if face == 0 else d
		var tf := Transform3D(Basis(Vector3.UP,atan2(normal.x,normal.z)),p+normal*(d if face==0 else w)*.5)
		# Limestone plinth, fascia and recessed fluted pilasters.
		box(cell,tf,Vector3(0,.3,.03),Vector3(length,.28,.15),dark)
		box(cell,tf,Vector3(0,3.61,.055),Vector3(length,.64,.14),paint)
		for signum in [-1,1]:
			var x: float = (length*.5-.47)*signum
			box(cell,tf,Vector3(x,1.93,.084),Vector3(.58,3.66,.19),stone)
			for k in 4:
				box(cell,tf,Vector3(x+(k-1.5)*.107,1.91,.19),Vector3(.043,3.21,.038),metal)
		if face == 1:
			box(cell,tf,Vector3(0,3.61,.68),Vector3(length*.52,.65,.12),dark)
			if p.length()<70:
				var title: String = ["BOTÁNICA","PANADERÍA","BARRIO SUR","CAFÉ CENTRAL"][typ]
				get_parent().place_sign(title,tf*Vector3(0,3.6,.755),tf.basis.get_euler().y,48,.009,"gold")
		for f in range(0,int((h*.72-.3)/2.55),2):
			var y := 4.33+2.55*f
			if face == 0 and p.length()<63. and typ%2==0 and absf(y-maxf(8.5,h*.30)) < 3.45:
				continue
			var span := length*.54
			var off := 0. if typ%2==0 else (.17*length if f%4==0 else -.17*length)
			var bal := tf.translated_local(Vector3(off,y,0))
			box(cell,bal,Vector3(0,0,.34),Vector3(span,.185,1.35),stone)
			box(cell,bal,Vector3(0,.56,.91),Vector3(span,.83,.067),paint)
			for side in [-1,1]:
				box(cell,bal,Vector3(side*(span*.5-.04),.57,.37),Vector3(.082,.85,1.17),dark)
			for rail in 3:
				box(cell,bal,Vector3((rail-1)*span*.48,.64,.964),Vector3(.065,1.05,.066),metal)
			box(cell,bal,Vector3(0,1.16,.96),Vector3(span,.061,.074),metal)
			if f <= 4:
				box(cell,bal,Vector3(-span*.32,.94,.97),Vector3(1.42,.28,.36),Color("#a55b43"))
				if not shrubs.has(cell):
					shrubs[cell] = []
				shrubs[cell].append([bal*Transform3D(Basis.from_scale(Vector3(.40,.24,.34)),Vector3(-span*.32,.32,1.01)),Color.WHITE])
		# Suspended shop flag, beyond head height.
		if face == 0 and p.length()<63. and typ%2==0:
			continue
		var blade := tf.translated_local(Vector3(-length*.39,4.67,.83))
		box(cell,blade,Vector3(0,.87,-.55),Vector3(.08,.07,1.14),metal)
		box(cell,blade,Vector3.ZERO,Vector3(.18,1.68,.93),paint)
		for k in 4:
			box(cell,blade,Vector3(0,(k-1.5)*.32,0),Vector3(.2,.14,.44-.075*k),stone)

func tree(cell: Vector2i,p: Vector3) -> void:
	if not trees.has(cell):
		trees[cell] = []
	var s := 1.+.155*sin(p.x+p.z)
	trees[cell].append([Transform3D(Basis(Vector3.UP,p.x).scaled(Vector3.ONE*s),p),Color.WHITE])
	var t := Transform3D(Basis.IDENTITY,p)
	for j in 4:
		box(cell,t,Vector3(0,.27+.071*j,0),Vector3(2.075,.046,2.075),Color("#966646"))

func batch(list: Array,mesh: Mesh,mat: Material,custom: bool,shadows: bool) -> void:
	var mm := MultiMesh.new()
	mm.mesh = mesh
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not custom
	mm.use_custom_data = custom
	mm.instance_count = list.size()
	for i in list.size():
		mm.set_instance_transform(i,list[i][0])
		if custom:
			mm.set_instance_custom_data(i,list[i][1])
		else:
			mm.set_instance_color(i,list[i][1])
	var visual := MultiMeshInstance3D.new()
	visual.multimesh = mm
	visual.material_override = mat
	if not shadows:
		visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(visual)

func finish(city) -> void:
	var quad := QuadMesh.new()
	for list in panes.values():
		batch(list,quad,glass,true,false)
	var grove := preload("res://shooter/grove.gd").new().build()
	var leaves := ShaderMaterial.new()
	leaves.shader = preload("res://shooter/leaves.gdshader")
	var shrub := preload("res://shooter/grove.gd").new().build_shrub()
	for list in shrubs.values():
		batch(list,shrub,leaves,false,false)
	shrubs.clear()
	for list in trees.values():
		batch(list,grove,leaves,false,true)
	for list in accents.values():
		batch(list,city.meshes.box,shade,false,true)
	trees.clear()
	accents.clear()
	panes.clear()
