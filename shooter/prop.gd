extends RefCounted
## Single opaque surface. Coordinates are local to the fictional receiver.
const IRON := Color("#424850")
const SLATE := Color("#293039")
const EDGE := Color("#737b82")
const DARK := Color("#14191e")
const BRASS := Color("#bc773b")
const INLAY := Color("#ffb754")
const FABRIC := Color("#485550")
const GLOVE := Color("#3e3935")
var st := SurfaceTool.new()

func point(p: Vector3,n: Vector3,color: Color,metal: float,edge := 0.) -> void:
	st.set_normal(n)
	st.set_color(color)
	st.set_uv(Vector2(metal,edge))
	st.add_vertex(p)

func quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,col: Color,metal: float,edge := .0) -> void:
	var n := (b-a).cross(c-a).normalized()
	for v: Vector3 in [a,c,b,a,d,c]:
		point(v,n,col,metal,edge)

func block(pos: Vector3, size: Vector3, color: Color, cut := .003, metal := .72, roll := .0) -> void:
	var h := size*.5
	var r := minf(cut,minf(h.x,h.y)*.77)
	var coords := [Vector2(-h.x+r,-h.y),Vector2(h.x-r,-h.y),Vector2(h.x,-h.y+r),Vector2(h.x,h.y-r),
		Vector2(h.x-r,h.y),Vector2(-h.x+r,h.y),Vector2(-h.x,h.y-r),Vector2(-h.x,-h.y+r)]
	var depth := Vector3.BACK*h.z
	var col := color.srgb_to_linear()
	for i in 8:
		var a: Vector2 = coords[i].rotated(roll)
		var b: Vector2 = coords[(i+1)%8].rotated(roll)
		var u := Vector3(a.x,a.y,0)
		var v := Vector3(b.x,b.y,0)
		quad(pos+u-depth,pos+v-depth,pos+v+depth,pos+u+depth,col,metal,.37 if i%2 and metal>.5 else .0)
		for s in [-1.,1.]:
			var normal := Vector3.BACK*float(s)
			var front := pos+depth*float(s)
			point(front,normal,col,metal)
			point(front+(v if s>0 else u),normal,col,metal)
			point(front+(u if s>0 else v),normal,col,metal)

func tube(a: Vector3,b: Vector3,r: float,t: float,color: Color,metal := .7,segments := 16) -> void:
	var axis := (b-a).normalized()
	var perp := axis.cross(Vector3.UP if absf(axis.y)<.91 else Vector3.RIGHT).normalized()
	var c := color.srgb_to_linear()
	for i in segments:
		var n := perp.rotated(axis,i*TAU/segments)
		var m := perp.rotated(axis,(i+1)*TAU/segments)
		var p := a+r*n
		var q := a+r*m
		var u := b+t*n
		var v := b+t*m
		for pair in [[p,n],[u,n],[v,m],[p,n],[v,m],[q,m],[a,-axis],[p,-axis],[q,-axis],[b,axis],[v,axis],[u,axis]]:
			point(pair[0],pair[1],c,metal)

func barrel() -> void:
	tube(Vector3(0,0,-.622),Vector3(0,0,-.27),.022,.021,SLATE)
	for z in [-.61,-.595,-.545,-.48,-.459]:
		tube(Vector3(0,0,z),Vector3(0,0,z+.012),.028,.029,IRON)
	for i in 7:
		var a := i*TAU/7
		block(Vector3(.024*sin(a),-.024*cos(a),-.574),Vector3(.009,.008,.052),DARK,.001,.74,a)
	block(Vector3(0,.003,-.335),Vector3(.09,.09,.249),SLATE,.017)
	for i in 9:
		var z := -.447+i*.024
		block(Vector3(0,.011,z),Vector3(.098,.083,.012),IRON,.016)
		block(Vector3(0,.061,z),Vector3(.051,.013,.014),DARK,.004)
	block(Vector3(0,.06,-.438),Vector3(.042,.046,.033),IRON)
	block(Vector3(0,.091,-.438),Vector3(.006,.025,.01),INLAY,.002,1.52)
	for side in [-1,1]:
		block(Vector3(.021*side,.084,-.438),Vector3(.009,.049,.021),SLATE)

func receiver() -> void:
	block(Vector3(0,-.006,-.058),Vector3(.123,.138,.351),SLATE,.019)
	block(Vector3(0,-.039,.062),Vector3(.135,.123,.253),DARK,.025,.3)
	block(Vector3(0,.018,-.062),Vector3(.132,.095,.32),IRON,.016)
	block(Vector3(0,.068,-.082),Vector3(.054,.011,.3),DARK)
	for i in 15:
		block(Vector3(0,.077,-.229+i*.02),Vector3(.061,.012,.012),IRON,.003)
	for side in [-1.,1.]:
		block(Vector3(.066*side,.006,-.134),Vector3(.004,.03,.117),DARK)
		block(Vector3(.069*side,.008,-.145),Vector3(.004,.019,.076),EDGE)
		block(Vector3(.067*side,-.018,-.144),Vector3(.005,.004,.149),BRASS)
		block(Vector3(.066*side,.004,.029),Vector3(.015,.071,.115),SLATE,.005)
		for i in 6:
			block(Vector3(.075*side,.01,.002+i*.011),Vector3(.007,.044,.005),IRON,.001)
		for z in [-.207,-.053,.081]:
			tube(Vector3(side*.062,.014,z),Vector3(side*.076,.014,z),.008,.007,EDGE)
			tube(Vector3(side*.076,.014,z),Vector3(side*.077,.014,z),.004,.004,DARK,.3,6)
	block(Vector3(0,-.012,.136),Vector3(.144,.131,.062),SLATE,.024,.21)
	block(Vector3(0,.006,.17),Vector3(.106,.076,.011),DARK,.01)
	for i in 4:
		block(Vector3(0,-.029+i*.009,.178),Vector3(.082,.004,.008),IRON,.002,.22)
	# Amber infinity inlay and recessed counter plate.
	block(Vector3(0,.079,.107),Vector3(.067,.035,.016),DARK,.004,.45)
	for i in 32:
		var a := i*TAU/32.
		var b := (i+1)*TAU/32.
		tube(Vector3(.021*cos(a),.079+.009*sin(a*2),.116),Vector3(.021*cos(b),.079+.009*sin(b*2),.116),.0014,.0014,INLAY,1.74,5)
	# Open reflex hood with a machined outer band and windage knob.
	block(Vector3(0,.084,-.024),Vector3(.101,.026,.109),SLATE,.005)
	block(Vector3(0,.097,-.024),Vector3(.083,.009,.102),SLATE,.003)
	for side in [-1.,1.]:
		block(Vector3(.041*side,.125,-.041),Vector3(.014,.067,.052),SLATE,.003,.66,.09*side)
		block(Vector3(.041*side,.126,-.01),Vector3(.016,.068,.009),IRON,.004,.72,.09*side)
		block(Vector3(.034*side,.161,-.04),Vector3(.014,.029,.055),IRON,.003,.62,.84*side)
		tube(Vector3(.034*side,.087,.03),Vector3(.034*side,.087,.035),.005,.005,EDGE)
	block(Vector3(0,.17,-.041),Vector3(.058,.012,.057),SLATE)
	block(Vector3(0,.108,-.038),Vector3(.064,.012,.089),DARK,.003,.26)
	tube(Vector3(-.046,.1,-.042),Vector3(-.066,.1,-.042),.019,.018,DARK)
	tube(Vector3(-.062,.1,-.042),Vector3(-.068,.1,-.042),.016,.014,IRON)
	for i in 12:
		var p := Vector3(0,.1,-.042)+Vector3.UP.rotated(Vector3.RIGHT,TAU*i/12)*.018
		tube(p+Vector3.LEFT*.049,p+Vector3.LEFT*.062,.002,.002,EDGE,.65,6)

func sleeves() -> void:
	# Tapered field jacket and layered fabric cuff leading to the support palm.
	var wrist := Vector3(-.104,-.073,-.274)
	var elbow := Vector3(-.327,-.226,.064)
	for i in 17:
		var a := i/17.
		var b := (i+1)/17.
		var rad := .054+.033*a
		tube(wrist.lerp(elbow,a),wrist.lerp(elbow,b),rad+.004*sin(i*1.46),rad+.004*sin((i+1)*1.46),FABRIC,-1.)
	tube(wrist,wrist.lerp(elbow,.14),.061,.067,SLATE,-1.)
	tube(wrist.lerp(elbow,.06),wrist.lerp(elbow,.078),.065,.066,BRASS,.31)
	tube(wrist,Vector3(-.034,-.051,-.353),.051,.046,GLOVE,-1.)
	tube(Vector3(-.075,-.056,-.362),Vector3(-.064,-.06,-.26),.046,.042,GLOVE,-1.)
	for i in 4:
		var z := -.384+i*.029
		var palm := Vector3(-.066,-.054,z)
		var joint := Vector3(-.005,-.065,z)
		var end := Vector3(.055,-.041,z)
		tube(palm,joint,.017,.016,GLOVE,-1.)
		tube(joint,end,.016,.014,SLATE,-1.)
		tube(end,end+Vector3(0,.044,0),.014,.011,GLOVE,-1.)
		block(palm+Vector3(-.03,.008,0),Vector3(.026,.037,.023),SLATE,.01,.18,.46)
	for j in 4:
		var a := .18+j*.024
		tube(wrist.lerp(elbow,a),wrist.lerp(elbow,a+.009),.066,.066,SLATE,-1.)
	var thumb := Vector3(-.063,.017,-.314)
	tube(wrist,thumb,.036,.022,GLOVE,-1.)
	tube(wrist+Vector3.LEFT*.015,thumb+Vector3.LEFT*.012,.028,.018,SLATE,-1.)
	for j in 3:
		block(wrist+Vector3(-.027,.032+j*.013,-.017),Vector3(.02,.009,.048),GLOVE,.004,.13,-.44)
	tube(thumb,Vector3(-.047,.029,-.383),.022,.015,GLOVE,-1.)
	tube(Vector3(-.066,.02,-.336),Vector3(-.055,.03,-.375),.019,.014,SLATE,-1.)
	tube(Vector3(.039,-.097,.04),Vector3(.202,-.173,.195),.06,.082,FABRIC,-1.)
	tube(Vector3(.039,-.097,.04),Vector3(.065,-.095,-.042),.059,.041,GLOVE,-1.)

func build() -> ArrayMesh:
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	barrel()
	receiver()
	sleeves()
	st.index()
	return st.commit()
