extends RefCounted
## Named costume kit. Reuses the fitted collar and curved cloth construction
## from Lian; variation is in layering, outline, proportions and ornament.
const Parts = preload("res://scripts/presentation/world/part_mesh.gd")
const Cloth = preload("res://scripts/presentation/world/lian_model.gd")
const Portrait = preload("res://scripts/presentation/world/named_portrait.gd")
const Hands = preload("res://scripts/presentation/world/named_hands.gd")

static func dress(figure: Node3D) -> void:
	var look: Dictionary = figure.look
	figure.surface.set_shader_parameter("rim_power",0.10+0.19*figure.realm)
	figure.surface.set_shader_parameter("material_exposure",0.68)
	figure.surface.set_shader_parameter("soft_shading",0.73)
	var line: ShaderMaterial = figure.surface.next_pass
	line.set_shader_parameter("width",0.003)
	line.set_shader_parameter("sink",0.022)
	var skin := Color("dfb49b") if look.model in ["hong","ford_captain","ford_lord","gate_guard"] else Color("f2cfba")
	if not look.get("face",{}).is_empty():
		skin = Portrait.skin_of(look.face)
	var light: bool = look.model in ["hong","su","yulan"]
	var armour: bool = look.get("build","") == "armour"
	_torso(figure,skin,armour)
	Portrait.build(figure)
	for side: String in ["r","l"]:
		_arm(figure,side,armour)
		_leg(figure,side,armour)
	Hands.attach(figure,skin,1.0 if light else 0.82)
	_skirt(figure,armour)
	if light or look.model == "attendant":
		_meditation(figure)

static func _torso(figure: Node3D, skin: Color, armour: bool) -> void:
	var look: Dictionary = figure.look
	var robe := Color(look.robe)
	var trim := Color(look.trim)
	var under := Color(look.under)
	var sash := Color(look.sash)
	var parts := Parts.new()
	# Preserve the exact collar-fitting source shape (also used by Lian).
	parts.tube([Vector3(0,-0.075,0),Vector3(0,0.005,0),Vector3(0,0.10,0),Vector3(0,0.23,0.006),Vector3(0,0.34,0.004),Vector3(0,0.39,-0.002),Vector3(0,0.43,-0.004)],[Vector2(0.137,0.104),Vector2(0.128,0.093),Vector2(0.117,0.093),Vector2(0.145,0.114),Vector2(0.162,0.104),Vector2(0.148,0.085),Vector2(0.059,0.057)],robe)
	var base: Array = parts.commit().surface_get_arrays(0)
	parts.tube([Vector3(0,0.389,0.003),Vector3(0,0.45,0.006),Vector3(0,0.515,0.012)],[Vector2(0.051,0.043),Vector2(0.039,0.041),Vector2(0.041,0.041)],skin)
	for side: float in [-1.0,1.0]:
		parts.add(Cloth._collar(base,side,0.027,0.012 if side<0 else 0.021),Transform3D.IDENTITY,under if side<0 else trim)
		parts.add(Cloth._collar(base,side,0.003,0.017 if side<0 else 0.026,0.023),Transform3D.IDENTITY,trim.lightened(0.4))
	parts.tube([Vector3(0,-0.008,0),Vector3(0,0.055,0),Vector3(0,0.092,0)],[Vector2(0.132,0.106),Vector2(0.130,0.105),Vector2(0.122,0.099)],sash)
	for height: float in [0.013,0.073]:
		parts.tube([Vector3(0,height,0),Vector3(0,height+0.007,0)],[Vector2(0.134,0.109),Vector2(0.134,0.109)],trim)
	parts.ball(Vector3(0,0.052,0.116),Vector3(0.027,0.019,0.01),trim.lightened(0.35))
	parts.ball(Vector3(0,0.052,0.125),Vector3(0.012,0.012,0.004),Color(look.glow))
	if armour or look.model == "hong":
		# Fitted lamellar chest guard with individual overlapping lames,
		# swept contour, and a contrasting belt rather than a box torso.
		for row in 4:
			var y: float = 0.11+row*0.057
			var width: float = 0.126+row*0.012
			parts.tube([Vector3(0,y,0),Vector3(0,y+0.047,0)],[Vector2(width,0.140+row*0.002),Vector2(width+0.004,0.142+row*0.002)],under.darkened(0.12))
			for x: float in [-0.07,0.0,0.07]:
				parts.ball(Vector3(x,y+0.014,0.15-absf(x)*0.2),Vector3(0.005,0.005,0.006),trim)
		parts.ball(Vector3(0,0.277,0.159),Vector3(0.032,0.033,0.01),trim)
		parts.ball(Vector3(0,0.277,0.169),Vector3(0.017,0.018,0.005),robe)
	elif look.model == "su":
		# Heron scholar's green over-collar and long jade clasp.
		parts.rod(Vector3(-0.035,0.31,0.131),Vector3(0.023,0.24,0.132),0.003,trim.lightened(0.35))
		parts.ball(Vector3(0.023,0.24,0.136),Vector3(0.010,0.018,0.006),Color("c6ead2"))
	# Distinct motif on the back: flame, wings or officer badge.
	var center := Vector3(0,0.25,-0.123)
	if look.model == "hong":
		for i in 3:
			var x: float = (i-1)*0.026
			parts.tube([center+Vector3(x,-0.025,0),center+Vector3(x*1.1,0.013,-0.006),center+Vector3(x*0.7+0.008,0.052,-0.004)],[Vector2(0.017,0.006),Vector2(0.011,0.005),Vector2(0.001,0.001)],trim)
	elif look.model == "yulan":
		# A plum branch struck by lightning, as the sect's first seat wore it.
		parts.tube([center+Vector3(-0.02,-0.05,0),center+Vector3(0.016,-0.012,-0.005),center+Vector3(-0.012,0.014,-0.005),center+Vector3(0.022,0.062,0)],[Vector2(0.008,0.004),Vector2(0.008,0.004),Vector2(0.007,0.004),Vector2(0.001,0.001)],trim)
	elif look.model == "su":
		for side: float in [-1.0,1.0]:
			for i in 3:
				parts.tube([center,center+Vector3(side*(0.025+i*0.012),0.025,-0.004),center+Vector3(side*(0.04+i*0.015),0.056-i*0.018,0)],[Vector2(0.008,0.004),Vector2(0.010,0.004),Vector2(0.001,0.001)],trim)
	else:
		parts.ball(center,Vector3(0.045,0.045,0.008),trim)
		parts.ball(center+Vector3(0,0,-0.007),Vector3(0.031,0.031,0.005),under)
	if look.has("mantle"):
		# A travelling cape to the ribs, worn through ten winters.
		var felt := Color(look.mantle)
		var drop: Array = [Vector3(0.415,0.10,0.088),Vector3(0.37,0.20,0.145),Vector3(0.25,0.245,0.185),Vector3(0.10,0.262,0.205)]
		parts.add(Cloth._panel(drop,0.85,TAU-0.85,0,1,0.02,0),Transform3D.IDENTITY,felt,0,0.3,felt.darkened(0.3),0.4,0.10)
		parts.add(Cloth._panel(drop,0.85,TAU-0.85,0.90,1,0.026,0),Transform3D.IDENTITY,trim,0,0.3,null,0.4,0.10)
		parts.tube([Vector3(0,0.385,-0.012),Vector3(0,0.43,-0.016),Vector3(0,0.458,-0.014)],[Vector2(0.112,0.100),Vector2(0.104,0.095),Vector2(0.070,0.067)],felt.lightened(0.12))
	if look.has("cloak"):
		# From the shoulders down the back, open in front, with a thick roll at the neck.
		var cloth := Color(look.cloak)
		var fall: Array = [Vector3(0.415,0.10,0.088),Vector3(0.36,0.185,0.135),Vector3(0.16,0.215,0.185),Vector3(-0.15,0.255,0.235),Vector3(-0.50,0.315,0.30),Vector3(-0.78,0.36,0.36)]
		parts.add(Cloth._panel(fall,1.25,TAU-1.25,0,1,0.02,0),Transform3D.IDENTITY,cloth,0,0.5,cloth.darkened(0.35),0.3,-0.78)
		parts.add(Cloth._panel(fall,1.25,TAU-1.25,0.95,1,0.026,0),Transform3D.IDENTITY,trim,0,0.5,null,0.3,-0.78)
		parts.tube([Vector3(0,0.385,-0.012),Vector3(0,0.425,-0.016),Vector3(0,0.452,-0.014)],[Vector2(0.118,0.104),Vector2(0.104,0.094),Vector2(0.068,0.066)],cloth.lightened(0.08))
	figure._put("torso",parts)

static func _arm(figure: Node3D, side: String, armour: bool) -> void:
	var look: Dictionary = figure.look
	var robe := Color(look.robe)
	var trim := Color(look.trim)
	var under := Color(look.under)
	var martial: bool = armour or look.model in ["hong","yulan"]
	var upper := Parts.new()
	upper.fine = 0.9
	upper.tube([Vector3(0,0.045,0),Vector3(0,0.015,0),Vector3(0,-0.085,0),Vector3(0,-0.17,-0.006),Vector3(0,-0.275,-0.008)],[Vector2(0.044,0.052),Vector2(0.067,0.063),Vector2(0.061,0.063),Vector2(0.054,0.057),Vector2(0.046,0.052)],robe)
	if martial:
		# Shoulder lames pivot with the arm, leaving its sweep free.
		var heavy: float = 1.14 if armour else 1.0
		for i in 3:
			var y: float = -0.015-i*0.050
			upper.tube([Vector3(0,y+0.024,0),Vector3(0,y-0.032,0)],[Vector2((0.070-i*0.006)*heavy,0.077*heavy),Vector2((0.084-i*0.007)*heavy,0.087*heavy)],trim.darkened(0.23 if i%2==0 else 0.43))
	figure._put("arm_"+side,upper)
	var fore := Parts.new()
	fore.fine = 0.9
	fore.tube([Vector3.ZERO,Vector3(0,-0.085,0),Vector3(0,-0.17,0),Vector3(0,-0.245,0)],[Vector2(0.04,0.043),Vector2(0.035,0.036),Vector2(0.03,0.033),Vector2(0.027,0.029)],under)
	if martial:
		fore.tube([Vector3(0,-0.034,0),Vector3(0,-0.105,0),Vector3(0,-0.21,0)],[Vector2(0.047,0.049),Vector2(0.051,0.053),Vector2(0.033,0.035)],robe.darkened(0.26))
		for y: float in [-0.055,-0.18]:
			fore.tube([Vector3(0,y,0),Vector3(0,y-0.012,0)],[Vector2(0.053,0.055),Vector2(0.047,0.05)],trim)
	else:
		var sleeve_scale := Vector3(0.82,1,0.88) if look.model == "su" else Vector3(0.95,1,0.88)
		var fit := Transform3D(Basis.from_scale(sleeve_scale),Vector3.ZERO)
		fore.add(Cloth._sleeve(0,0.92,0),fit,robe,0,0.32,under,0.025,-0.205)
		fore.add(Cloth._sleeve(0.92,0.98,0.002),fit,trim,0,0.32,null,0.025,-0.205)
		fore.add(Cloth._sleeve(0.98,1,0.003),fit,trim.lightened(0.35),0,0.32,null,0.025,-0.205)
	if look.model == "yulan":
		# The irons, with a link of the chain still on each. She has kept them.
		fore.tube([Vector3(0,-0.196,0),Vector3(0,-0.222,0)],[Vector2(0.046,0.048),Vector2(0.046,0.048)],Color("55565e"))
		fore.ring(Vector3(0,-0.232,0.044),0.016,0.005,Color("6d6f78"),0,Vector3(PI*0.5,0,0))
	fore.tube([Vector3(0,-0.212,0),Vector3(0,-0.245,0)],[Vector2(0.031,0.033),Vector2(0.027,0.030)],trim.darkened(0.42))
	figure._put("fore_"+side,fore)

static func _leg(figure: Node3D, side: String, armour: bool) -> void:
	var look: Dictionary = figure.look
	var under := Color(look.under)
	var trim := Color(look.trim)
	var boot := under.darkened(0.32)
	var thigh := Parts.new()
	thigh.fine = 0.8
	thigh.tube([Vector3(0,0.025,0),Vector3(0,-0.18,0),Vector3(0,-0.43,0)],[0.077,0.069,0.05],under)
	figure._put("leg_"+side,thigh)
	var shin := Parts.new()
	shin.fine = 0.9
	shin.tube([Vector3(0,0.02,0),Vector3(0,-0.17,0),Vector3(0,-0.40,0)],[0.052,0.046,0.032],under.lightened(0.16))
	var high: float = -0.16 if armour or look.model in ["hong","yulan"] else -0.28
	shin.tube([Vector3(0,high,0),Vector3(0,-0.38,0),Vector3(0,-0.43,0.022),Vector3(0,-0.441,0.087)],[Vector2(0.052,0.049),Vector2(0.044,0.036),Vector2(0.042,0.035),Vector2(0.034,0.020)],boot)
	shin.tube([Vector3(0,high+0.003,0),Vector3(0,high-0.01,0)],[0.055,0.053],trim)
	figure._put("shin_"+side,shin)

static func _skirt(figure: Node3D, armour: bool) -> void:
	var look: Dictionary = figure.look
	var robe := Color(look.robe)
	var trim := Color(look.trim)
	var under := Color(look.under)
	var sash := Color(look.sash)
	var parts := Parts.new()
	parts.fine = 0.85
	var martial: bool = armour or look.model in ["hong","yulan"]
	var rows: Array = []
	if martial:
		# Split coat to the knees: exposes tall boots and reads as a fighter.
		rows = [Vector3(0.04,0.143,0.115),Vector3(-0.13,0.19,0.158),Vector3(-0.32,0.255,0.22),Vector3(-0.55,0.30,0.255)]
	else:
		# Scholar's long, soft taper. Keep the front open below the wrap.
		rows = [Vector3(0.04,0.14,0.115),Vector3(-0.14,0.17,0.14),Vector3(-0.32,0.215,0.18),Vector3(-0.55,0.26,0.235),Vector3(-0.79,0.30,0.28)]
	var lowest: float = rows.back().x
	parts.add(Cloth._panel(rows,0.50,TAU-0.50,0,1,0,0.14),Transform3D.IDENTITY,under,0,0.33,robe,0.04,lowest)
	parts.add(Cloth._panel(rows,0.72,TAU-0.72,0,1,0.012,0.14),Transform3D.IDENTITY,robe,0,0.42,under,0.04,lowest)
	parts.add(Cloth._panel(rows,0.72,TAU-0.72,0.92,1,0.016,0.14),Transform3D.IDENTITY,trim,0,0.42,null,0.04,lowest)
	for start: float in [0.72,TAU-0.79]:
		parts.add(Cloth._panel(rows,start,start+0.07,0,1,0.018,0.14),Transform3D.IDENTITY,trim,0,0.42,null,0.04,lowest)
	parts.add(Cloth._panel(rows,-0.77,0.77,0,0.43,0.035,0.025),Transform3D.IDENTITY,under,0,0.30,robe,0.04,lowest)
	if martial:
		# Gold-edged side panels with visible overlap and contrasting rear stripe.
		for side: float in [-1.0,1.0]:
			var a: float = 1.15 if side>0 else TAU-2.05
			parts.add(Cloth._panel(rows,a,a+0.9,0.08,0.82,0.026,0.14),Transform3D.IDENTITY,sash,0,0.40,trim,0.04,lowest)
			parts.add(Cloth._panel(rows,a,a+0.9,0.78,0.82,0.030,0.14),Transform3D.IDENTITY,trim.lightened(0.2),0,0.40,null,0.04,lowest)
	else:
		# Heron archival silk: pointed contrasting lapels and feather trim.
		for side: float in [-1.0,1.0]:
			var start: float = 1.2 if side>0 else TAU-2.1
			parts.add(Cloth._panel(rows,start,start+0.9,0.04,0.84,0.02,0.14),Transform3D.IDENTITY,trim,0,0.42,under,0.04,lowest)
		for i in 5:
			var at: Vector2 = Vector2(2.25+i*0.45,0.79-absf(i-2)*0.03)
			parts.add(Cloth._embroidery(rows,at,Vector2(0.05,0.035)),Transform3D.IDENTITY,trim.lightened(0.44),0,0.42,null,0.04,lowest)
	# Surface-sampled sash ends sit outside the front wrap, not inside silk.
	for angle: float in [-0.26,0.08]:
		var t: float = 0.62 if martial else 0.75
		parts.add(Cloth._panel(rows,angle,angle+0.15,0.02,t,0.055,0.025),Transform3D.IDENTITY,sash,0,0.35,trim,0.04,lowest)
	figure._put("skirt",parts)

static func _meditation(figure: Node3D) -> void:
	var legs := Parts.new()
	legs.fine = 0.9
	var under := Color(figure.look.under)
	for side: float in [-1.0,1.0]:
		legs.tube([Vector3(side*0.06,-0.035,0),Vector3(side*0.18,-0.08,0.14),Vector3(side*0.27,-0.115,0.20),Vector3(side*0.22,-0.15,0.24),Vector3(-side*0.10,-0.17,0.31)],[Vector2(0.075,0.067),Vector2(0.075,0.061),Vector2(0.069,0.06),Vector2(0.058,0.048),Vector2(0.04,0.038)],under)
		legs.ball(Vector3(-side*0.115,-0.17,0.302),Vector3(0.072,0.035,0.044),under.darkened(0.35))
	figure.seated_legs = figure._put("hips",legs)
	figure.seated_legs.visible = false
