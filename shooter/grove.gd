extends RefCounted
# Shared crown with radial normals, irregular boughs and bent lanceolate leaves.
var rng := RandomNumberGenerator.new()
var st := SurfaceTool.new()

func vertex(p: Vector3, n: Vector3, c: Color, tip := 0.) -> void:
	st.set_color(c)
	st.set_uv(Vector2(0,tip))
	st.set_normal(n)
	st.add_vertex(p)

func branch(a: Vector3,b: Vector3,r: float,t: float) -> void:
	var axis := (b-a).normalized()
	var rot := axis.cross(Vector3.FORWARD).normalized()
	for i in 7:
		var n := rot.rotated(axis,i*TAU/7)
		var m := rot.rotated(axis,(i+1)*TAU/7)
		var c := Color("#584034").lightened(rng.randf()*.035).srgb_to_linear()
		vertex(a+n*r,n,c)
		vertex(b+n*t,n,c)
		vertex(b+m*t,m,c)
		vertex(a+n*r,n,c)
		vertex(a+m*r,m,c)
		vertex(b+m*t,m,c)

func build() -> ArrayMesh:
	rng.seed = 10157
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	branch(Vector3.ZERO,Vector3(0,2.3,0),.19,.109)
	for i in 17:
		var side := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)
		var height := 2.9+i*.129
		var root := Vector3.UP*(1.56+i*.058)
		var node := side*.47+Vector3.UP*lerpf(root.y,height,.54)
		var center := side*rng.randf_range(.78,1.47)*(1.-smoothstep(10.,19.,i))+Vector3.UP*height
		branch(root,node,.073,.041)
		branch(node,center,.043,.01)
		for j in 12:
			var base := center+Vector3(rng.randf_range(-.69,.69),rng.randf_range(-.55,.53),rng.randf_range(-.67,.67))
			branch(center,base,.021,.005)
			var hue := rng.randf_range(.185,.259)
			for k in 18:
				var angle := rng.randf_range(0,TAU)
				var n := Vector3.RIGHT.rotated(Vector3.UP,angle)
				var wing := Vector3.FORWARD.rotated(Vector3.UP,angle)*rng.randf_range(.051,.137)
				var end := (n+Vector3.UP*rng.randf_range(-.95,1.0))*rng.randf_range(.19,.45)
				var p := base+end*rng.randf_range(.0,.7)
				var normal := (n+Vector3.UP*rng.randf_range(.17,1.6)).normalized()
				var col := Color.from_hsv(hue,rng.randf_range(.49,.85),rng.randf_range(.32,.65)).srgb_to_linear()
				var mid := p+end*.4+Vector3.UP*.075
				vertex(p,normal,col*.65)
				vertex(mid+wing,normal,col)
				vertex(p+end,normal,col*1.29,1.)
				vertex(p,normal,col*.74)
				vertex(mid-wing,normal,col)
				vertex(p+end,normal,col*1.29,1.)
	return st.commit()
