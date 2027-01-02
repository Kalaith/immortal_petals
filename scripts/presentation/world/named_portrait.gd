extends RefCounted
## Canonical named faces. Shared sectioned head surface, individually shaped
## eyes, brows, hair silhouettes and costume emblems. Lian's approved art
## stays in her own module.
const Parts = preload("res://scripts/presentation/world/part_mesh.gd")
const Face = preload("res://scripts/presentation/world/lian_portrait.gd")

## The shade of somebody with a face of her own, for her neck and hands too.
static func skin_of(shape: Dictionary) -> Color:
	return Color("f8dcc9").lerp(Color("dcae8e"),shape.skin)


static func build(figure: Node3D) -> void:
	var look: Dictionary = figure.look
	var id: String = look.model
	var male: bool = look.has("build")
	var older: bool = id in ["bell_elder","sovereign"] or look.has("old")
	var skin := Color("dfb49b") if id in ["hong","ford_captain","ford_lord","gate_guard"] else Color("f2cfba")
	# Somebody with a face of her own (rules/faces.gd): every junior.
	var shape: Dictionary = look.get("face",{})
	if not shape.is_empty():
		skin = skin_of(shape)
	if id == "shan":
		skin = Color("c88860")
	var hair := Color(look.hair)
	var trim := Color(look.trim)
	var size := Vector3(1.035,0.98,1.0) if id == "hong" else Vector3(0.94,1.045,0.99)
	if id == "shan":
		size = Vector3(1.08,1.01,1.025)
	if male:
		size = Vector3(1.08,1.04,1.04) if look.build == "armour" else Vector3(0.99,1.07,1.01)
	if not shape.is_empty():
		size *= Vector3(shape.wide,shape.long,1.0)
	var head := Parts.new()
	head.add(Face._head_surface(shape),Transform3D.IDENTITY,skin)
	for side: float in [-1.0,1.0]:
		head.ball(Vector3(side*0.092,0.101,-0.004),Vector3(0.015,0.029,0.018),skin)
	figure._put("head",head).scale = size
	var face := Parts.new()
	face.fine = 1.0 if not male else 0.85
	for side: float in [-1.0,1.0]:
		var expression: float = 0.72 if id == "shan" else 0.82 if male or id == "hong" else 0.90 if id == "yulan" else 1.08
		var slant: float = 0.012 if id in ["hong","shan","ford_lord","bell_warden"] else 0.003
		Face._eyes(face,side,Color(look.eyes),expression,slant,hair,shape)
		if not male:
			face.rod(Vector3(side*0.102,0.085,0.009),Vector3(side*0.105,0.045,0.013),0.002,trim)
			face.ball(Vector3(side*0.105,0.04,0.013),Vector3(0.006,0.013,0.005),trim.lightened(0.22))
		if id == "yulan":
			# Ten years out of doors, at the corners of her eyes.
			Face._stroke(face,[Vector2(side*0.066,0.106),Vector2(side*0.074,0.103),Vector2(side*0.079,0.098)],0.0008,skin.darkened(0.16),0.002)
		elif older:
			Face._stroke(face,[Vector2(side*0.05,0.110),Vector2(side*0.065,0.102),Vector2(side*0.073,0.096)],0.001,skin.darkened(0.20),0.002)
	if not shape.is_empty():
		_mouth(face,shape,skin)
		_mark(face,shape,skin)
	else:
		Face._face_ellipse(face,Vector2(0,0.062),Vector2(0.019 if id == "hong" else 0.015,0.004),Color("a76b61") if male else Color("b87972"),0.0018)
		Face._stroke(face,[Vector2(-0.017,0.064),Vector2(-0.006,0.060),Vector2(0.007,0.060),Vector2(0.017,0.064 if id == "su" else 0.060)],0.0012,Color("784d4d"),0.003)
	if id == "hong":
		Face._face_ellipse(face,Vector2(0,0.165),Vector2(0.006,0.009),Color("b44835"),0.002)
	elif id == "su":
		Face._face_ellipse(face,Vector2(0,0.169),Vector2(0.003,0.006),trim,0.002)
	elif id == "yulan":
		Face._stroke(face,[Vector2(0.004,0.182),Vector2(-0.004,0.171),Vector2(0.004,0.167),Vector2(-0.003,0.154)],0.0016,Color("8f6fd0"),0.002)
	elif id in ["ford_captain","shan"]:
		Face._stroke(face,[Vector2(0.063,0.159),Vector2(0.058,0.137),Vector2(0.051,0.109),Vector2(0.04,0.091)],0.002,Color("9a5042"),0.003,shape)
	if look.has("mask"):
		# White lacquer with two slits and a gold line down the middle.
		var plate := Color(look.mask)
		face.ball(Vector3(0,0.108,0.050),Vector3(0.088,0.116,0.066),plate)
		for side: float in [-1.0,1.0]:
			face.ball(Vector3(side*0.036,0.118,0.108),Vector3(0.020,0.0045,0.010),Color("1c1820"))
		face.rod(Vector3(0,0.135,0.117),Vector3(0,0.200,0.088),0.003,trim)
		face.ball(Vector3(0,0.062,0.106),Vector3(0.010,0.0035,0.008),trim)
	figure._put("head",face,false).scale = size
	var cap := Parts.new()
	cap.fine = 1.0 if not male else 0.90
	_hair(cap,look,figure.realm)
	figure._put("head",cap).scale = size

## Her own mouth: how wide, how full, and whether its corners go up or down.
static func _mouth(face: Parts, shape: Dictionary, skin: Color) -> void:
	var wide: float = 0.017*float(shape.mouth_wide)
	var full: float = 0.0042*float(shape.mouth_full)
	var lift: float = shape.mouth_lift
	Face._face_ellipse(face,Vector2(0,0.0615),Vector2(wide*0.9,full),skin.lerp(Color("a8504f"),0.55),0.0018,shape)
	Face._stroke(face,[Vector2(-wide,0.062+lift),Vector2(-wide*0.38,0.0603),Vector2(wide*0.38,0.0603),Vector2(wide,0.062+lift)],0.0012,Color("784d4d"),0.003,shape)


static func _mark(face: Parts, shape: Dictionary, skin: Color) -> void:
	var side: float = shape.mark_side
	if shape.mark == "mole":
		Face._face_ellipse(face,Vector2(side*0.031,0.073),Vector2(0.0022,0.0022),Color("5a3a34"),0.0016,shape)
	elif shape.mark == "freckles":
		for spot: Vector2 in [Vector2(0.027,0.103),Vector2(0.036,0.097),Vector2(0.045,0.104),Vector2(0.053,0.098),Vector2(0.040,0.109)]:
			for over: float in [-1.0,1.0]:
				Face._face_ellipse(face,Vector2(over*spot.x+side*0.002,spot.y),Vector2(0.0015,0.0015),skin.darkened(0.24),0.0014,shape)


static func _hair(parts: Parts, look: Dictionary, realm: int) -> void:
	var hair := Color(look.hair)
	var shine := hair.lightened(0.09)
	var trim := Color(look.trim)
	var id: String = look.model
	var style: String = look.hair_style
	parts.ball(Vector3(0,0.178,-0.035),Vector3(0.108,0.082,0.108),hair)
	for side: float in [-1.0,1.0]:
		# Sleek tapered temple locks, with the ponytail swept off-centre.
		var shift: float = 0.022 if id == "hong" else 0.0
		parts.tube([Vector3(shift,0.237,0.015),Vector3(side*0.038+shift,0.224,0.068),Vector3(side*0.077,0.191,0.069),Vector3(side*0.096,0.141,0.045),Vector3(side*0.095,0.102,0.032)],[Vector2(0.012,0.015),Vector2(0.024,0.018),Vector2(0.020,0.019),Vector2(0.012,0.014),Vector2(0.001,0.001)],shine if side<0 else hair)
		if not look.has("build") and id != "shan":
			var length: float = 0.10 if id == "hong" else 0.23
			parts.tube([Vector3(side*0.086,0.18,0.02),Vector3(side*0.099,0.09,0.02),Vector3(side*0.103,-length*0.48,0.048),Vector3(side*0.074,-length,0.05)],[Vector2(0.025,0.02),Vector2(0.015,0.014),Vector2(0.012,0.012),Vector2(0.001,0.001)],hair,0,0.28,shine)
	match style:
		"quarry":
			parts.ball(Vector3(0,.139,-.069),Vector3(.097,.113,.081),hair)
			parts.ball(Vector3(0,.272,-.084),Vector3(.082,.071,.079),hair)
			for i in 7:
				parts.ring(Vector3(0,.25+i*.009,-.084),.073,.007,shine if i%3==1 else hair,0,Vector3(.24,0,i*.1))
			parts.ring(Vector3(0,.239,-.078),.067,.009,Color("4ca987"))
			parts.rod(Vector3(-.124,.241,-.069),Vector3(.109,.283,-.073),.006,trim)
			for s: float in [-1,1]:
				parts.tube([Vector3(.013*s,.231,.046),Vector3(.074*s,.19,.078),Vector3(.089*s,.124,.066),Vector3(.073*s,.042*s,.084)],[.012,.009,.005,.001],hair,0,.35)
		"ponytail":
			parts.ball(Vector3(0,0.246,-0.075),Vector3(0.048,0.043,0.046),hair)
			parts.ring(Vector3(0,0.26,-0.092),0.036,0.008,trim,0.2,Vector3(-0.8,0,0))
			parts.tube([Vector3(0,0.26,-0.09),Vector3(0.01,0.285,-0.17),Vector3(0.035,0.14,-0.235),Vector3(0.065,-0.075,-0.25),Vector3(0.09,-0.31,-0.23),Vector3(0.05,-0.42,-0.25)],[Vector2(0.032,0.028),Vector2(0.049,0.037),Vector2(0.064,0.038),Vector2(0.055,0.034),Vector2(0.038,0.018),Vector2(0.001,0.001)],hair,0,0.8,shine)
			for side: float in [-1.0,1.0]:
				parts.tube([Vector3(0,0.263,-0.091),Vector3(side*0.075,0.21,-0.14),Vector3(side*0.11,0.04,-0.18),Vector3(side*0.13,-0.16,-0.16)],[Vector2(0.011,0.005),Vector2(0.02,0.004),Vector2(0.016,0.004),Vector2(0.002,0.001)],Color("b3282d"),0,0.55,trim)
		"braid":
			# One thick braid over the shoulder, and a white lock from the night she left.
			parts.ball(Vector3(0,0.215,-0.088),Vector3(0.05,0.045,0.04),hair)
			var line: Array = [Vector3(0,0.20,-0.10),Vector3(-0.045,0.11,-0.125),Vector3(-0.10,0.0,-0.085),Vector3(-0.125,-0.10,0.035),Vector3(-0.115,-0.20,0.105),Vector3(-0.10,-0.31,0.125),Vector3(-0.095,-0.41,0.125)]
			for index in line.size()-1:
				for half in 2:
					var knot: Vector3 = (line[index] as Vector3).lerp(line[index+1],half*0.5)
					parts.ball(knot,Vector3(0.036,0.034,0.032)*(1.0-index*0.06),hair if (index*2+half)%2==0 else shine)
			parts.ring(line.back(),0.021,0.008,trim,0.2)
			parts.tube([line.back(),(line.back() as Vector3)+Vector3(0,-0.05,0.004),(line.back() as Vector3)+Vector3(0.006,-0.11,0)],[Vector2(0.018,0.016),Vector2(0.024,0.018),Vector2(0.002,0.002)],hair)
			parts.tube([Vector3(0.03,0.245,0.02),Vector3(0.07,0.226,0.062),Vector3(0.098,0.16,0.056),Vector3(0.108,0.06,0.046),Vector3(0.098,-0.06,0.06)],[Vector2(0.010,0.008),Vector2(0.014,0.010),Vector2(0.012,0.010),Vector2(0.010,0.009),Vector2(0.001,0.001)],Color("dcd8e8"),0,0.28)
		"loops":
			for side: float in [-1.0,1.0]:
				parts.tube([Vector3(side*0.035,0.225,-0.045),Vector3(side*0.048,0.267,-0.046),Vector3(side*0.072,0.290,-0.048),Vector3(side*0.098,0.296,-0.048),Vector3(side*0.121,0.280,-0.047),Vector3(side*0.129,0.250,-0.045),Vector3(side*0.106,0.226,-0.043),Vector3(side*0.065,0.208,-0.041)],[Vector2(0.018,0.016),Vector2(0.022,0.02),Vector2(0.024,0.02),Vector2(0.023,0.02),Vector2(0.022,0.018),Vector2(0.019,0.016),Vector2(0.016,0.014),Vector2(0.008,0.008)],hair)
				parts.ball(Vector3(side*0.074,0.224,-0.009),Vector3(0.016,0.02,0.015),trim)
				parts.rod(Vector3(side*0.052,0.236,-0.01),Vector3(side*0.123,0.272,0.005),0.003,trim.lightened(0.5))
				parts.tube([Vector3(side*0.085,0.218,-0.04),Vector3(side*0.1,0.03,-0.095),Vector3(side*0.11,-0.25,-0.13)],[Vector2(0.009,0.003),Vector2(0.015,0.003),Vector2(0.004,0.001)],trim,0,0.75)
			parts.tube([Vector3(0,0.19,-0.073),Vector3(0,0.02,-0.118),Vector3(0,-0.22,-0.15),Vector3(0,-0.52,-0.19)],[Vector2(0.085,0.04),Vector2(0.098,0.044),Vector2(0.078,0.033),Vector2(0.012,0.007)],hair,0,0.65,shine)
		"long","crown":
			parts.tube([Vector3(0,0.195,-0.065),Vector3(0,0.02,-0.118),Vector3(0,-0.24,-0.155),Vector3(0,-0.50,-0.18)],[Vector2(0.082,0.045),Vector2(0.099,0.038),Vector2(0.083,0.029),Vector2(0.007,0.006)],hair,0,0.75,shine)
			parts.ball(Vector3(0,0.249,-0.042),Vector3(0.044,0.038,0.042),hair)
			parts.rod(Vector3(-0.11,0.245,-0.037),Vector3(0.11,0.26,-0.037),0.005,trim)
		"topknot":
			parts.tube([Vector3(0,0.222,-0.045),Vector3(0,0.266,-0.045),Vector3(0,0.305,-0.042)],[Vector2(0.032,0.032),Vector2(0.039,0.031),Vector2(0.01,0.009)],hair)
			parts.tube([Vector3(0,0.245,-0.045),Vector3(0,0.259,-0.045)],[0.04,0.04],trim)
		"hat":
			var hat := CylinderMesh.new()
			hat.bottom_radius = 0.32
			hat.top_radius = 0.035
			hat.height = 0.14
			hat.radial_segments = 24
			parts.add(hat,Transform3D(Basis.IDENTITY,Vector3(0,0.275,0)),trim.darkened(0.28))
			parts.ring(Vector3(0,0.205,0),0.32,0.007,trim)
	if id in ["bell_elder","bell_acolyte","sovereign","ford_lord"] or look.has("old"):
		# Age and rank read through the tapered beard rather than a face recolour.
		var length: float = 0.12 if id == "bell_elder" or look.has("old") else 0.048
		parts.tube([Vector3(0,0.052,0.086),Vector3(0,0.020,0.086),Vector3(0,-length*0.6,0.082),Vector3(0,-length,0.075)],[Vector2(0.032,0.012),Vector2(0.035,0.017),Vector2(0.021,0.014),Vector2(0.002,0.002)],hair,0,0.15,shine)
		for side: float in [-1.0,1.0]:
			parts.tube([Vector3(side*0.005,0.077,0.097),Vector3(side*0.022,0.072,0.093),Vector3(side*0.039,0.059,0.081)],[Vector2(0.005,0.004),Vector2(0.007,0.005),Vector2(0.001,0.001)],hair)
	if look.has("hat"):
		# A wide straw cone against sun and rain.
		var straw := Color(look.hat)
		parts.rod(Vector3(0,0.155,-0.01),Vector3(0,0.315,-0.01),0.235,straw,0.0,0.012)
		for rim: float in [0.232,0.165,0.095]:
			parts.ring(Vector3(0,0.155+(0.235-rim)*0.72,-0.01),rim,0.005,straw.darkened(0.25))
	if style == "crown" or (realm > 0 and id != "shan" and not look.has("build")):
		for i in 5:
			var a: float = (i-2)*0.42
			var pos := Vector3(sin(a)*0.083,0.228,cos(a)*0.074)
			parts.rod(pos,pos+Vector3(sin(a)*0.018,0.071-absf(i-2)*0.013,0),0.006,trim.lightened(0.35),0.2,0.002)
