extends RefCounted
## Lian Ruoxue's white and ice-blue hanfu is fitted to the existing animated
## bone hierarchy. One body draw per region; no expensive cloth simulation.
const Parts = preload("res://scripts/presentation/world/part_mesh.gd")
const Portrait = preload("res://scripts/presentation/world/lian_portrait.gd")
const IVORY := Color("e7e8e9")
const PALE := Color("9ebad8")
const BLUE := Color("486898")
const NAVY := Color("2f4f86")
const SILVER := Color("c1d6e1")
const GOLD := Color("cba56a")
const SKIN := Color("f2cfba")
static var _collars: Dictionary = {}
# Skirt sections: height, width, depth. Open outer panel and fitted inner robe
# use distinct silhouettes; shared hem parameters keep the trim on the cloth.
const INNER: Array = [
	Vector3(0.035, 0.132, 0.105),
	Vector3(-0.08, 0.164, 0.131),
	Vector3(-0.23, 0.187, 0.155),
	Vector3(-0.42, 0.226, 0.198),
	Vector3(-0.64, 0.282, 0.255),
	Vector3(-0.80, 0.322, 0.291),
	Vector3(-0.885, 0.346, 0.309),
]
const OUTER: Array = [
	Vector3(0.04, 0.145, 0.119),
	Vector3(-0.09, 0.182, 0.151),
	Vector3(-0.23, 0.207, 0.178),
	Vector3(-0.42, 0.251, 0.222),
	Vector3(-0.60, 0.301, 0.276),
	Vector3(-0.72, 0.341, 0.316),
	Vector3(-0.765, 0.354, 0.338),
]


static func dress(figure: Node3D) -> void:
	# Skin, hair and cloth share the existing tint, hit flash and flutter shader.
	figure.surface.set_shader_parameter("rim_power", 0.10 + 0.19 * figure.realm)
	figure.surface.set_shader_parameter("material_exposure", 0.68)
	figure.surface.set_shader_parameter("soft_shading", 0.73)
	var line: ShaderMaterial = figure.surface.next_pass
	line.set_shader_parameter("width", 0.003)
	line.set_shader_parameter("sink", 0.022)
	_torso(figure)
	Portrait.build(figure)
	for side: String in ["r", "l"]:
		_arm(figure, side)
		_leg(figure, side)
	_skirt(figure)
	_meditation(figure)


static func _torso(figure: Node3D) -> void:
	var parts := Parts.new()
	# The torso narrows at the belted waist and widens gently at the shoulders.
	parts.tube([Vector3(0,-0.075,0), Vector3(0,0.005,0), Vector3(0,0.10,0), Vector3(0,0.23,0.006), Vector3(0,0.34,0.004), Vector3(0,0.39,-0.002), Vector3(0,0.43,-0.004)],
		[Vector2(0.137,0.104), Vector2(0.128,0.093), Vector2(0.117,0.093), Vector2(0.145,0.114), Vector2(0.162,0.104), Vector2(0.148,0.085), Vector2(0.059,0.057)], IVORY)
	var torso: Array = parts.commit().surface_get_arrays(0)
	parts.tube([Vector3(0,0.389,0.003),Vector3(0,0.45,0.006),Vector3(0,0.515,0.012)], [Vector2(0.051,0.043),Vector2(0.039,0.041),Vector2(0.041,0.041)], SKIN)
	# A broad cloth collar follows the fitted chest profile. Draw flat
	# bands with shared sections instead of tubes that disappear into silk.
	for side: float in [-1.0,1.0]:
		parts.add(_collar(torso, side, 0.027, 0.012 if side < 0 else 0.021), Transform3D.IDENTITY, PALE if side < 0 else BLUE)
		parts.add(_collar(torso, side, 0.003, 0.017 if side < 0 else 0.026, 0.023), Transform3D.IDENTITY, SILVER)
	# Broad woven sash and geometric clasp; distinct pale band reads on camera.
	parts.tube([Vector3(0,-0.008,0),Vector3(0,0.055,0),Vector3(0,0.092,0)], [Vector2(0.132,0.106),Vector2(0.13,0.105),Vector2(0.122,0.099)], NAVY)
	for height: float in [0.013,0.073]:
		parts.tube([Vector3(0,height,0),Vector3(0,height+0.008,0)], [Vector2(0.134,0.108),Vector2(0.134,0.108)], SILVER)
	parts.ball(Vector3(0,0.052,0.112),Vector3(0.025,0.019,0.009), GOLD)
	parts.ball(Vector3(0,0.052,0.121),Vector3(0.012,0.012,0.005), Color("88c8e2"))
	# Small branch and five-petalled crest on the back, readable from gameplay.
	_plum(parts, Vector3(0,0.273,-0.113), 0.035, true)
	figure._put("torso", parts)


static func _arm(figure: Node3D, side: String) -> void:
	var outer := Parts.new()
	# A smooth upper sleeve covers the shoulder and overlaps the elbow.
	outer.tube([Vector3(0,0.045,0),Vector3(0,0.015,0),Vector3(0,-0.085,0),Vector3(0,-0.17,-0.006),Vector3(0,-0.275,-0.008)], [Vector2(0.044,0.052),Vector2(0.067,0.063),Vector2(0.061,0.063),Vector2(0.054,0.057),Vector2(0.046,0.052)], IVORY)
	figure._put("arm_" + side, outer)
	var fore := Parts.new()
	# Nested sleeve: the smaller fitted bracer remains attached to the wrist;
	# the outer sleeve descends and widens in folded silk. The opening is
	# at the wrist and the cuff curves around its actual edge.
	fore.tube([Vector3.ZERO,Vector3(0,-0.085,0),Vector3(0,-0.17,0),Vector3(0,-0.251,0)], [Vector2(0.040,0.043),Vector2(0.034,0.036),Vector2(0.030,0.033),Vector2(0.030,0.035)], PALE)
	fore.add(_sleeve(0.0,0.92,0.0), Transform3D.IDENTITY, IVORY, 0.0, 0.38, PALE, 0.025, -0.23)
	fore.add(_sleeve(0.92,0.98,0.002), Transform3D.IDENTITY, BLUE, 0.0, 0.38, null, 0.025, -0.23)
	fore.add(_sleeve(0.98,1.0,0.003), Transform3D.IDENTITY, SILVER, 0.0, 0.38, null, 0.025, -0.23)
	fore.tube([Vector3(0,-0.222,0),Vector3(0,-0.257,0)], [Vector2(0.032,0.036),Vector2(0.030,0.034)], NAVY)
	figure._put("fore_" + side, fore)
	var hand := Parts.new()
	# Compact, slightly curled palm with thumb: no spherical mitten.
	hand.tube([Vector3(0,0.005,0),Vector3(0,-0.026,0.004),Vector3(0,-0.051,0.006),Vector3(0,-0.068,0.01)], [Vector2(0.025,0.025),Vector2(0.027,0.024),Vector2(0.025,0.023),Vector2(0.017,0.02)], SKIN)
	var thumb_side: float = 1.0 if side == "r" else -1.0
	hand.tube([Vector3(thumb_side*0.019,-0.02,0.009),Vector3(thumb_side*0.028,-0.039,0.023),Vector3(thumb_side*0.012,-0.05,0.029)],[0.009,0.009,0.006], SKIN)
	figure._put("hand_" + side, hand)


static func _leg(figure: Node3D, side: String) -> void:
	var thigh := Parts.new()
	thigh.tube([Vector3(0,0.025,0),Vector3(0,-0.18,0),Vector3(0,-0.42,0)],[0.077,0.069,0.05], PALE)
	figure._put("leg_" + side, thigh)
	var shin := Parts.new()
	shin.tube([Vector3(0,0.02,0),Vector3(0,-0.17,0),Vector3(0,-0.40,0)],[0.052,0.046,0.032], Color("d9dfe6"))
	# Cloth shoes with shaped toe and ankle instead of a floating sphere.
	shin.tube([Vector3(0,-0.28,0),Vector3(0,-0.38,0),Vector3(0,-0.43,0.022),Vector3(0,-0.441,0.087)],[Vector2(0.048,0.043),Vector2(0.044,0.036),Vector2(0.042,0.035),Vector2(0.034,0.020)], NAVY)
	shin.tube([Vector3(0,-0.296,0),Vector3(0,-0.312,0)],[0.05,0.049], SILVER)
	figure._put("shin_" + side, shin)


static func _skirt(figure: Node3D) -> void:
	var parts := Parts.new()
	# Inner skirt stays closed but has a raised, pleated opening over the
	# shoes. The outer coat is truly open in front, a blue panel under ivory.
	parts.add(_panel(INNER, 0.60, TAU-0.60, 0, 1, 0.009, 0.22), Transform3D.IDENTITY, PALE, 0, 0.36, BLUE.lightened(0.30), 0.035, -0.885)
	parts.add(_panel(INNER, 0.60, TAU-0.60, 0.95, 1, 0.012, 0.22), Transform3D.IDENTITY, BLUE, 0, 0.36, null, 0.035, -0.885)
	# Front wrap stays closed at the hips and ends above the knees. This
	# gives the ride-away coat a modest, layered silhouette while legs can
	# make a running stride through the open front below it.
	parts.add(_panel(INNER, -0.63, 0.63, 0.0, 0.52, 0.018, 0.04),
		Transform3D.IDENTITY, PALE, 0, 0.36, IVORY, 0.035, -0.885)
	parts.add(_panel(INNER, -0.63, 0.63, 0.49, 0.52, 0.022, 0.04),
		Transform3D.IDENTITY, BLUE, 0, 0.36, null, 0.035, -0.885)
	parts.add(_panel(OUTER, 0.78, TAU-0.78, 0, 1, 0.006, 0.22),Transform3D.IDENTITY, IVORY, 0, 0.48, PALE, 0.04, -0.765)
	parts.add(_panel(OUTER, 0.78, TAU-0.78, 0.91, 1, 0.009, 0.22),Transform3D.IDENTITY, BLUE, 0, 0.48, null, 0.04, -0.765)
	# Matching border on the open front edges, sampled from the same mesh.
	for start: float in [0.78, TAU-0.85]:
		parts.add(_panel(OUTER, start, start+0.07, 0, 1, 0.011, 0.22),Transform3D.IDENTITY, BLUE, 0, 0.48, null, 0.04, -0.765)
	# Tapered sash tails lie over the inner panel instead of crossing the
	# torso or extending into midair at the knees.
	for side: float in [-1.0, 1.0]:
		var length: float = 0.54 if side < 0 else 0.44
		parts.tube([Vector3(side*0.018,0.025,0.126),Vector3(side*0.026,-0.16,0.17),Vector3(side*0.052,-0.32,0.201),Vector3(side*0.081,-length,0.247)],
			[Vector2(0.030,0.007),Vector2(0.029,0.006),Vector2(0.034,0.005),Vector2(0.021,0.004)], NAVY, 0.0, 0.4, BLUE)
	# Deep blue asymmetrical over-panel and a small embroidered blossom
	# branch, following the same curved and fluttering cloth surface.
	parts.add(_panel(OUTER, 1.35, 3.90, 0.07, 0.92, 0.018, 0.22),
		Transform3D.IDENTITY, BLUE, 0, 0.48, NAVY, 0.04, -0.765)
	parts.add(_panel(OUTER, 1.35, 3.90, 0.89, 0.92, 0.024, 0.22),
		Transform3D.IDENTITY, SILVER, 0, 0.48, null, 0.04, -0.765)
	for design: Vector2 in [Vector2(2.05,0.59),Vector2(2.27,0.70),Vector2(2.57,0.78),Vector2(2.84,0.64),Vector2(3.20,0.82)]:
		for petal in 5:
			var a: float = TAU * petal / 5.0
			var at: Vector2 = design + Vector2(cos(a)*0.070, sin(a)*0.026)
			parts.add(_embroidery(OUTER, at, Vector2(0.049,0.025)), Transform3D.IDENTITY, IVORY, 0, 0.48, null, 0.04, -0.765)
		parts.add(_embroidery(OUTER,design,Vector2(0.036,0.014)),Transform3D.IDENTITY,GOLD,0,0.48,null,0.04,-0.765)
	figure._put("skirt", parts)


static func _panel_at(rows: Array, angle: float, t: float, inset: float, rise: float) -> Vector3:
	var at: float = clampf(t, 0, 1) * (rows.size() - 1)
	var lo: int = mini(int(at), rows.size() - 2)
	var row: Vector3 = (rows[lo] as Vector3).lerp(rows[lo + 1], at - lo)
	var ripple: float = 1 + 0.065 * sin(angle * 8.0 + t * 2.1) * t
	var lift: float = rise * pow(maxf(cos(angle), 0), 2.0) * t
	return Vector3(sin(angle) * (row.y + inset) * ripple, row.x + lift + 0.009 * sin(angle * 5.0) * t, cos(angle) * (row.z + inset) * ripple)


static func _panel(rows: Array, begin: float, end: float, low: float, high: float, inset: float, rise: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides: int = maxi(3, int(36.0 * (end - begin) / TAU))
	var levels: int = maxi(2, int(20.0 * (high - low)))
	var stride: int = sides + 1
	for face in 2:
		for j in range(levels + 1):
			var t: float = lerpf(low, high, float(j) / levels)
			for i in range(sides + 1):
				var a: float = lerpf(begin,end,float(i) / sides)
				tool.add_vertex(_panel_at(rows,a,t,inset - face*0.004,rise))
	for face in 2:
		var start: int = face * (levels + 1) * stride
		for j in levels:
			for i in sides:
				var a: int = start + j * stride + i
				var b: int = a + 1
				var indices: Array = [a,b,a+stride,b,b+stride,a+stride]
				if face != 0:
					indices.reverse()
				for index: int in indices:
					tool.add_index(index)
	tool.generate_normals()
	return tool.commit()


static func _plum(parts: Parts, center: Vector3, scale: float, back: bool) -> void:
	for i in 5:
		var a: float = TAU * i / 5.0
		var at: Vector3 = center + Vector3(cos(a) * scale * 0.55, sin(a) * scale * 0.55, -0.003 if back else 0.003)
		parts.ball(at, Vector3(scale * 0.31, scale * 0.31, 0.004), BLUE.lightened(0.4))
	parts.ball(center + Vector3(0,0,-0.006 if back else 0.006), Vector3(scale*0.21, scale*0.21, 0.004), GOLD)


static func _collar(source: Array, side: float, half_width: float, lift: float, edge: float = 0.0) -> ArrayMesh:
	var key: Array = [side,half_width,lift,edge]
	if _collars.has(key):
		return _collars[key]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Sample densely across the actual torso silhouette so the collar never
	# crosses under curved chest triangles between authored landmarks.
	var verts: PackedVector3Array = source[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = source[Mesh.ARRAY_INDEX]
	var rows := 32
	var across := 5
	for i in range(rows+1):
		var u: float = float(i) / rows
		var y: float = lerpf(0.420,0.083,u)
		var x: float = side * (lerpf(0.038,-0.081,u)+edge)
		for j in range(across+1):
			var a: float = x + half_width * (float(j)/across*2-1)
			var nearest: float = -INF
			for k in range(0,indices.size(),3):
				var v1: Vector3 = verts[indices[k]]
				var v2: Vector3 = verts[indices[k+1]]
				var v3: Vector3 = verts[indices[k+2]]
				if a < minf(v1.x,minf(v2.x,v3.x)) or a > maxf(v1.x,maxf(v2.x,v3.x)):
					continue
				if y < minf(v1.y,minf(v2.y,v3.y)) or y > maxf(v1.y,maxf(v2.y,v3.y)):
					continue
				var hit: Variant = Geometry3D.ray_intersects_triangle(Vector3(a,y,1),Vector3(0,0,-1),v1,v2,v3)
				if hit != null:
					nearest = maxf(nearest,(hit as Vector3).z)
			if nearest == -INF:
				nearest = 0.04
			tool.add_vertex(Vector3(a,y,nearest+lift))
	var stride: int = across+1
	for i in rows:
		for j in across:
			var a: int = i*stride+j
			for k in [a,a+1,a+stride,a+1,a+stride+1,a+stride]:
				tool.add_index(k)
	tool.generate_normals()
	var built: ArrayMesh = tool.commit()
	_collars[key] = built
	return built


static func _sleeve(low: float, high: float, extra: float) -> ArrayMesh:
	# Open-ended bell sleeve: two silk surfaces, no flat cap across wrist.
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 24
	var layers: int = maxi(2,int(16*(high-low)))
	var stride: int = sides
	for side in 2:
		for i in range(layers+1):
			var t: float = lerpf(low,high,float(i)/layers)
			var y: float = lerpf(0.025,-0.23,t)
			var w: float = lerpf(0.052,0.089,t*t) + extra - side*0.004
			var d: float = lerpf(0.057,0.142,t*t) + extra - side*0.004
			for j in sides:
				var a: float = TAU * j / sides
				var ripple: float = 1 + sin(a*5.0+t)*0.045*t
				tool.add_vertex(Vector3(sin(a)*w*ripple,y,cos(a)*d*ripple - t*t*0.063))
	for side in 2:
		var base: int = side*(layers+1)*stride
		for i in layers:
			for j in sides:
				var a: int = base+i*stride+j
				var b: int = base+i*stride+(j+1)%sides
				var order: Array = [a,b,a+stride,b,b+stride,a+stride]
				if side > 0:
					order.reverse()
				for k: int in order:
					tool.add_index(k)
	tool.generate_normals()
	return tool.commit()

static func _embroidery(rows: Array, center: Vector2, radius: Vector2) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.add_vertex(_panel_at(rows,center.x,center.y,0.03,0.22))
	for i in 12:
		var a: float = TAU * i / 12.0
		var p: Vector2 = center+Vector2(cos(a),sin(a))*radius
		tool.add_vertex(_panel_at(rows,p.x,p.y,0.03,0.22))
	for i in 12:
		for k in [0,i+1,(i+1)%12+1]:
			tool.add_index(k)
	tool.generate_normals()
	return tool.commit()

static func _meditation(figure: Node3D) -> void:
	# The generic standing rig hides its legs while seated. Provide folded
	# legs at the actual seated hip height (0.24m) so poses have support.
	var legs := Parts.new()
	for side: float in [-1.0,1.0]:
		legs.tube([Vector3(side*0.06,-0.035,0),Vector3(side*0.18,-0.08,0.14),Vector3(side*0.27,-0.115,0.20),Vector3(side*0.22,-0.15,0.24),Vector3(-side*0.10,-0.17,0.31)],
			[Vector2(0.075,0.067),Vector2(0.075,0.061),Vector2(0.069,0.060),Vector2(0.058,0.048),Vector2(0.04,0.038)], PALE)
		legs.ball(Vector3(-side*0.115,-0.17,0.302),Vector3(0.072,0.035,0.044),NAVY,0.0,Vector3(0,side*0.20,0))
	figure.seated_legs = figure._put("hips",legs)
	figure.seated_legs.visible = false