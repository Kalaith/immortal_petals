extends RefCounted
## Tie Shan. Parts are in the moving bone's local frame, facing +Z.
const Parts = preload("res://scripts/presentation/world/part_mesh.gd")
const Cloth = preload("res://scripts/presentation/world/lian_model.gd")
const Kit = preload("res://scripts/presentation/world/named_model.gd")
const Portrait = preload("res://scripts/presentation/world/named_portrait.gd")
const Hands = preload("res://scripts/presentation/world/named_hands.gd")
const SKIN := Color("c88860")
const HIDE := Color("44312a")
const IRON := Color("34353b")
const GOLD := Color("cd9855")
const JADE := Color("4ca987")
const LINEN := Color("ceba95")
const FRONT := Vector3(PI/2,0,0)

static func dress(f: Node3D) -> void:
	f.surface.set_shader_parameter("material_exposure",0.72)
	f.surface.set_shader_parameter("soft_shading",0.68)
	f.surface.next_pass.set_shader_parameter("width",0.0024)
	f.surface.next_pass.set_shader_parameter("sink",0.018)
	Portrait.build(f)
	var vest := Parts.new()
	vest.tube([Vector3(0,-.08,0),Vector3.ZERO,Vector3(0,.13,0),Vector3(0,.24,.012),Vector3(0,.31,.012),Vector3(0,.385,0),Vector3(0,.42,0)],
		[Vector2(.16,.12),Vector2(.146,.11),Vector2(.135,.108),Vector2(.174,.132),Vector2(.19,.141),Vector2(.195,.092),Vector2(.085,.07)],Color("615641"))
	vest.tube([Vector3(0,.37,0),Vector3(0,.45,0),Vector3(0,.52,.013)],[.063,.05,.046],SKIN)
	for s: float in [-1,1]:
		vest.tube([Vector3(.13*s,.403,-.04),Vector3(.116*s,.392,.089),Vector3(.070*s,.311,.153),Vector3(-.06*s,.185,.117),Vector3(-.116*s,.105,.067)],
			[.041,.04,Vector2(.038,.014),Vector2(.036,.016),.022],HIDE)
		for j in 4:
			vest.ball(Vector3(s*(.077+j*.012),.31+j*.021,.17-j*.015),Vector3.ONE*.006,GOLD)
	# Overlapping waist plates and a rolled linen hood.
	for i in 4:
		var y := .065+i*.038
		vest.tube([Vector3(0,y,0),Vector3(0,y+.042,0)],[Vector2(.153,.122),Vector2(.147,.117)],IRON.lightened(i*.026))
		vest.tube([Vector3(0,y,0),Vector3(0,y+.006,0)],[Vector2(.155,.125),Vector2(.154,.124)],GOLD)
	for i in 3:
		vest.ball(Vector3(0,.387+i*.022,-.05),Vector3(.192-i*.026,.052,.137),LINEN.darkened(.24-i*.08))
	vest.tube([Vector3(0,-.016,0),Vector3(0,.057,0),Vector3(0,.086,0)],[Vector2(.16,.134),Vector2(.154,.13),Vector2(.15,.128)],Color("33564a"))
	vest.ball(Vector3(0,.034,.135),Vector3(.049,.048,.014),HIDE)
	vest.ring(Vector3(0,.034,.147),.039,.006,GOLD,0,FRONT)
	vest.ring(Vector3(0,.034,.151),.022,.008,JADE,.15,FRONT)
	# The baldric continues over her back and carries a stamped bronze clasp.
	vest.tube([Vector3(-.137,.387,-.042),Vector3(-.114,.32,-.128),Vector3(.02,.189,-.136),Vector3(.111,.08,-.088)],
		[.035,Vector2(.035,.014),Vector2(.039,.014),.028],HIDE)
	vest.ring(Vector3(-.055,.258,-.15),.033,.006,GOLD,0,FRONT)
	for i in 3:
		var h := .032 if i==1 else .02
		vest.rod(Vector3((i-1)*.016-.055,.243,-.15),Vector3((i-1)*.016-.055,.243+h,-.15),.004,GOLD)
	f._put("torso",vest)
	var panels := Parts.new()
	for i in 9:
		var a := .76+i*.59
		var drop := .42+.22*sin(a*.5)+.066*sin(i*7.8)
		var rows := [Vector3(-.005,.162,.135),Vector3(-.14,.215,.162),Vector3(-drop*.7,.25,.215),Vector3(-drop,.285,.25)]
		panels.add(Cloth._panel(rows,a-.33,a+.33,0,1,.008,0),Transform3D.IDENTITY,HIDE if i%2 else Color("525336"),0,.65,IRON,.0,-drop)
		panels.add(Cloth._panel(rows,a-.32,a+.32,.86,.88,.012,0),Transform3D.IDENTITY,GOLD,0,.65,null,.0,-drop)
	var apron := Parts.new()
	apron.tube([Vector3(0,0,.123),Vector3(-.023,-.14,.165),Vector3(-.062,-.37,.209),Vector3(-.1,-.53,.24)],
		[Vector2(.092,.02),Vector2(.106,.014),Vector2(.084,.009),Vector2(.018,.003)],Color("315346"),0,.78)
	for i in 3:
		var p := Vector3(.09+i*.021,-.045-i*.049,.159)
		panels.ring(p,.03,.007,GOLD if i==1 else JADE,.1,FRONT)
	for j in 3:
		var y := -.198-.055*j
		for s: float in [-1,1]:
			apron.rod(Vector3(-.04,y,.207),Vector3(-.04+.053*s,y-.044,.211),.005,GOLD)
	f._put("skirt",panels)
	f.bones["apron"] = f._put("skirt",apron)
	for side: String in ["r","l"]:
		_limbs(f,side)
	Hands.attach(f,SKIN,1.0)
	Kit._meditation(f)

static func _limbs(f: Node3D, side: String) -> void:
	var s := -1.0 if side=="r" else 1.0
	f.bones["arm_"+side].position.x = s*.201
	f.bones["leg_"+side].position.x = s*.099
	var arm := Parts.new()
	arm.tube([Vector3(0,.045,0),Vector3.ZERO,Vector3(0,-.09,0),Vector3(0,-.155,0),Vector3(0,-.24,0),Vector3(0,-.275,0)],
		[.045,.08,.068,.064,.047,.037],SKIN)
	arm.ball(Vector3(0,-.14,.028),Vector3(.054,.096,.048),SKIN)
	arm.ball(Vector3(.013*s,-.114,-.031),Vector3(.056,.105,.046),SKIN.darkened(.04))
	arm.ball(Vector3(.018*s,-.036,0),Vector3(.073,.098,.081),SKIN)
	for i in (3 if side=="r" else 1):
		var y := .015-i*.035
		arm.ball(Vector3(s*.012,y,0),Vector3(.097,.061,.101),IRON if side=="r" else LINEN)
		arm.ring(Vector3(.012*s,y-.02,0),.095,.005,GOLD)
	f._put("arm_"+side,arm)
	var fore := Parts.new()
	fore.ball(Vector3(0,-.003,0),Vector3.ONE*.048,SKIN)
	fore.tube([Vector3(0,.008,0),Vector3(0,-.061,0),Vector3(0,-.18,0),Vector3(0,-.254,0)],[.044,.054,.036,.03],SKIN)
	fore.tube([Vector3(0,-.045,0),Vector3(0,-.158,0),Vector3(0,-.24,0)],[.063,.047,.035],HIDE)
	for j in 9:
		var r := .069-j*.0035
		fore.ball(Vector3(0,-.062-j*.021,0),Vector3(r,.035,r),HIDE.lightened(.05*(j%3)),0,Vector3(.22,0,.18*s))
	for j in [0,4,8]:
		fore.ring(Vector3(0,-.064-j*.021,0),.063-j*.003,.005,GOLD)
	f._put("fore_"+side,fore)
	var thigh := Parts.new()
	thigh.tube([Vector3(0,.018,0),Vector3(0,-.12,0),Vector3(0,-.27,0),Vector3(0,-.437,0)],[.09,.101,.086,.06],Color("473730"))
	for j in 3:
		thigh.ring(Vector3(0,-.21-j*.027,0),.091-j*.002,.007,LINEN.darkened(.38))
	f._put("leg_"+side,thigh)
	var boot := Parts.new()
	boot.tube([Vector3(0,.042,0),Vector3(0,-.116,-.009),Vector3(0,-.36,0),Vector3(0,-.412,.021)],[.065,.079,.048,.055],HIDE)
	boot.ball(Vector3(0,-.407,.05),Vector3(.066,.052,.126),IRON)
	boot.ball(Vector3(0,-.066,.047),Vector3(.064,.124,.039),IRON)
	for j in 6:
		boot.ring(Vector3(0,-.129-j*.042,0),.082-j*.006,.008,GOLD if j==0 else HIDE.lightened(.18),0,Vector3(.13,0,.12*s))
	f._put("shin_"+side,boot)

## Twin concave cheeks, a bronze socket and a jade eye on either face.
static func axe(grade: int, edge: int, glow: Color) -> Parts:
	var p := Parts.new()
	var centre := Vector3(0,-.05,1.04)
	p.rod(Vector3(0,-.05,-.38),centre,.019,HIDE)
	for i in 19:
		var z := -.37+i*.075
		p.rod(Vector3(0,-.05,z),Vector3(0,-.05,z+.013),.021,GOLD if i%4==0 else IRON)
	p.rod(centre-Vector3.BACK*.18,centre+Vector3.BACK*.16,.059,IRON)
	p.rod(centre+Vector3.BACK*.145,centre+Vector3.BACK*.29,.062,GOLD,0,.001)
	for s: float in [-1,1]:
		var path: Array = []
		var widths: Array = []
		for i in 17:
			var u := (i-8)/8.0
			var out := .33-.141*u*u
			var inside := .017+.166*pow(absf(u),.65)
			path.append(centre+Vector3(0,s*(out+inside)*.5,.294*u))
			widths.append(Vector2(.028-.024*absf(u),(out-inside)*.5))
			if i>0:
				var v := u-.125
				p.rod(centre+Vector3(0,s*(.33-.141*v*v),.294*v),centre+Vector3(0,s*out,.294*u),.009,Color("e2d6bc") if grade==0 else glow,grade*.55)
		p.tube(path,widths,IRON)
		p.ring(centre+Vector3(.058*s,0,0),.056,.009,GOLD,0,Vector3(0,0,PI/2))
		p.ball(centre+Vector3(.059*s,0,0),Vector3(.016,.04,.04),JADE if edge==0 else glow,.2+grade*.4)
		for face: float in [-1,1]:
			for i in 12:
				var u := (i-6)/8.0
				var v := u+.125
				p.rod(centre+Vector3(.02*face,s*(.286-.141*u*u),.294*u),centre+Vector3(.02*face,s*(.286-.141*v*v),.294*v),.004,GOLD)
			for j in 3:
				p.ring(centre+Vector3(.025*face,s*(.167+.032*j),.063*(j-1)),.031-j*.004,.004,GOLD,.1,Vector3(0,0,PI/2))
	return p
