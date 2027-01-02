extends RefCounted
## Hand-shaped portrait in head-local metres, facing +Z. Every facial detail
## is fitted against the same head sections so side and three-quarter views
## keep the cheek, nose and eye placement coherent.
##
## A `shape` (rules/faces.gd) bends the head and what lies on it to somebody else's
## face. Without one, {}, everything is exactly as it was shaped for her. It never
## touches the head above the cheeks, where hair and ears are fitted.
const Parts = preload("res://scripts/presentation/world/part_mesh.gd")
const SKIN := Color("f2cfba")
const HAIR := Color("1d2436")
const INK := Color("34303b")
# y, half width, front radius, back radius, centre depth.
const SECTIONS: Array = [
	[0.012, 0.012, 0.023, 0.025, 0.037],
	[0.025, 0.042, 0.048, 0.049, 0.028],
	[0.046, 0.065, 0.064, 0.071, 0.015],
	[0.072, 0.083, 0.082, 0.083, 0.006],
	[0.100, 0.096, 0.090, 0.092, 0.002],
	[0.133, 0.096, 0.091, 0.100, 0.0],
	[0.162, 0.094, 0.092, 0.101, -0.003],
	[0.190, 0.087, 0.083, 0.091, -0.006],
	[0.218, 0.065, 0.065, 0.066, -0.008],
	[0.235, 0.029, 0.030, 0.032, -0.008],
	[0.242, 0.001, 0.001, 0.001, -0.008],
]


static func build(figure: Node3D) -> void:
	var head := Parts.new()
	head.add(_head_surface(), Transform3D.IDENTITY, SKIN)
	# Ears tuck beneath the side locks.
	for side: float in [-1.0, 1.0]:
		head.ball(Vector3(side * 0.092, 0.101, -0.004), Vector3(0.015, 0.029, 0.018), SKIN, 0.0, Vector3(0, 0, side * 0.12))
	figure._put("head", head)
	var face := Parts.new()
	for side: float in [-1.0, 1.0]:
		_eyes(face, side, Color(figure.look.eyes))
		# Narrow pale silver drop earrings.
		face.rod(Vector3(side * 0.102, 0.085, 0.009), Vector3(side * 0.104, 0.057, 0.011), 0.002, Color("d9ddda"), 0.1)
		face.ball(Vector3(side * 0.104, 0.051, 0.011), Vector3(0.005, 0.011, 0.005), Color("c4e8fa"), 0.15)
	# Controlled, relaxed expression rather than an extruded sphere for lips.
	_face_ellipse(face, Vector2(0, 0.061), Vector2(0.017, 0.004), Color("ce9287"), 0.0015)
	_stroke(face, [Vector2(-0.017, 0.063), Vector2(-0.009, 0.060), Vector2(0, 0.059), Vector2(0.009, 0.060), Vector2(0.017, 0.063)], 0.0013, Color("985a64"), 0.003)
	_face_ellipse(face, Vector2(0, 0.165), Vector2(0.0035, 0.007), Color("b66076"), 0.001)
	figure._put("head", face, false)
	var hair := Parts.new()
	_hair(hair, figure.realm)
	figure._put("head", hair)


static func _section(y: float, shape: Dictionary = {}) -> Vector4:
	if not shape.is_empty():
		var found: Vector4 = _section(y)
		# The corners of the jaw, and the chin below them.
		found.x *= 1.0 + float(shape.jaw) * _near(y, 0.056, 0.030) + float(shape.cheek) * 0.5 * _near(y, 0.082, 0.026) - float(shape.chin) * 9.0 * _near(y, 0.022, 0.026)
		return found
	for i in SECTIONS.size() - 1:
		var a: Array = SECTIONS[i]
		var b: Array = SECTIONS[i + 1]
		if y <= float(b[0]):
			var t: float = clampf((y - float(a[0])) / (float(b[0]) - float(a[0])), 0, 1)
			return Vector4(a[1], a[2], a[3], a[4]).lerp(Vector4(b[1], b[2], b[3], b[4]), t)
	var row: Array = SECTIONS.back()
	return Vector4(row[1], row[2], row[3], row[4])


## 1 at `middle` and nothing from `reach` away.
static func _near(y: float, middle: float, reach: float) -> float:
	return smoothstep(0.0, 1.0, clampf(1.0 - absf(y - middle) / reach, 0.0, 1.0))


static func _bell(x: float, y: float, cx: float, cy: float, rx: float, ry: float) -> float:
	return exp(-pow((x - cx) / rx, 2.0) - pow((y - cy) / ry, 2.0))


static func _relief(x: float, y: float, shape: Dictionary = {}) -> float:
	if not shape.is_empty():
		return (_relief(x, y)
			+ 0.010 * float(shape.bridge) * _bell(x, y, 0.0, 0.119, 0.014, 0.025)
			+ 0.016 * float(shape.nose) * _bell(x, y, 0.0, 0.096, 0.012, 0.011)
			+ 0.040 * float(shape.cheek) * _bell(absf(x), y, 0.050, 0.086, 0.024, 0.020))
	# Compact bridge and nose tip, not an attached bead; slight orbital recess.
	return (0.010 * _bell(x, y, 0.0, 0.119, 0.014, 0.025)
		+ 0.016 * _bell(x, y, 0.0, 0.096, 0.010, 0.011)
		- 0.004 * _bell(absf(x), y, 0.041, 0.130, 0.022, 0.015)
		+ 0.003 * _bell(absf(x), y, 0.055, 0.096, 0.022, 0.019))


static func _face_at(p: Vector2, lift: float = 0.0, shape: Dictionary = {}) -> Vector3:
	var s := _section(p.y, shape)
	var u: float = clampf(p.x / s.x, -0.999, 0.999)
	return Vector3(p.x, p.y, s.w + s.y * sqrt(1.0 - u * u) + _relief(p.x, p.y, shape) + lift)


static func _head_surface(shape: Dictionary = {}) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 36
	var sides := 40
	for j in rings:
		var y: float = lerpf(0.012, 0.242, float(j) / (rings - 1))
		var s := _section(y, shape)
		# A longer chin hangs lower; the mouth stays where it is.
		var drop: float = 0.0 if shape.is_empty() else float(shape.chin) * (1.0 - smoothstep(0.012, 0.055, y))
		for i in sides:
			var angle: float = TAU * float(i) / sides
			var x: float = sin(angle) * s.x
			var front: float = cos(angle)
			var depth: float = s.w + front * (s.y if front > 0 else s.z)
			if front > 0.0:
				depth += _relief(x, y, shape) * smoothstep(0.0, 0.5, front)
			tool.add_vertex(Vector3(x, y - drop, depth))
	for j in rings - 1:
		for i in sides:
			var a: int = j * sides + i
			var b: int = j * sides + (i + 1) % sides
			for index in [a, a + sides, b + sides, a, b + sides, b]:
				tool.add_index(index)
	tool.generate_normals()
	return tool.commit()


static func _patch(parts: Parts, points: PackedVector2Array, fill: Color, offset: float, shape: Dictionary = {}) -> void:
	var center := Vector2.ZERO
	for p in points:
		center += p
	center /= points.size()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.add_vertex(_face_at(center, offset, shape))
	for p in points:
		tool.add_vertex(_face_at(p, offset, shape))
	for i in points.size():
		# clockwise when viewed from the front (+Z)
		tool.add_index(0)
		tool.add_index((i + 1) % points.size() + 1)
		tool.add_index(i + 1)
	tool.generate_normals()
	parts.add(tool.commit(), Transform3D.IDENTITY, fill)


static func _face_ellipse(parts: Parts, center: Vector2, radius: Vector2, colour: Color, offset: float, shape: Dictionary = {}) -> void:
	var contour := PackedVector2Array()
	for i in 24:
		var a: float = TAU * i / 24.0
		contour.append(center + Vector2(cos(a), sin(a)) * radius)
	_patch(parts, contour, colour, offset, shape)


static func _stroke(parts: Parts, points: Array, width: float, colour: Color, lift: float, shape: Dictionary = {}) -> void:
	var path: Array = []
	var radii: Array = []
	for p: Vector2 in points:
		path.append(_face_at(p, lift, shape))
		radii.append(Vector2(width, width * 0.42))
	parts.tube(path, radii, colour, 0.0, 0.0, null, Vector3.UP)


static func _eyes(parts: Parts, side: float, iris: Color, openness: float = 1.0, slant: float = 0.006, brow: Color = HAIR, shape: Dictionary = {}) -> void:
	var cy := 0.127
	var big: float = shape.get("eye_size", 1.0)
	var out: float = shape.get("eye_apart", 0.0)
	openness *= float(shape.get("eye_open", 1.0)) * big
	slant += float(shape.get("eye_slant", 0.0))
	var contour := PackedVector2Array()
	var upper: Array = []
	var lower: Array = []
	for i in 17:
		var u: float = float(i) / 16.0
		var x: float = side * lerpf(0.017, 0.074, u)
		if not shape.is_empty():
			x = side * (0.0455 + (absf(x) - 0.0455) * big + out)
		var y: float = cy + u * slant + sin(PI * u) * 0.014 * openness
		upper.append(Vector2(x, y))
		lower.append(Vector2(x, cy + u * slant - sin(PI * u) * 0.009 * openness))
	if side > 0:
		contour.append_array(PackedVector2Array(lower))
		upper.reverse()
		contour.append_array(PackedVector2Array(upper))
		upper.reverse()
	else:
		contour.append_array(PackedVector2Array(upper))
		lower.reverse()
		contour.append_array(PackedVector2Array(lower))
		lower.reverse()
	_patch(parts, contour, Color("fff3e9"), 0.0014, shape)
	var center := Vector2(side * (0.044 + out), cy + 0.004 + (slant - 0.006) * 0.48)
	_face_ellipse(parts, center, Vector2(0.0115 * big, 0.0115 * openness), iris.darkened(0.45), 0.0032, shape)
	_face_ellipse(parts, center + Vector2(0.0, -0.002), Vector2(0.0105 * big, 0.009 * openness), iris, 0.004, shape)
	_face_ellipse(parts, center + Vector2(0.0, -0.0025), Vector2(0.0045 * big, 0.0075 * openness), INK, 0.0048, shape)
	_face_ellipse(parts, center + Vector2(-0.003, 0.0035), Vector2(0.003, 0.0028), Color("fff6ea"), 0.0055, shape)
	_stroke(parts, upper, 0.0019, INK, 0.005, shape)
	_stroke(parts, lower, 0.0009, Color("9a6777"), 0.0045, shape)
	var line: Array = [Vector2(side * 0.018, 0.155), Vector2(side * 0.036, 0.164), Vector2(side * 0.056, 0.165), Vector2(side * 0.074, 0.157)]
	if not shape.is_empty():
		for index in line.size():
			line[index] += Vector2(side * out, float(shape.brow_high) + float(shape.brow_slant) * (index / 1.5 - 1.0))
	_stroke(parts, line, 0.0022 * float(shape.get("brow_thick", 1.0)), brow, 0.002, shape)


static func _hair(parts: Parts, realm: int) -> void:
	# Cap covers the cranium; directional locks replace the old grape-like bangs.
	# One closed swept cap volume: fit above forehead and wrap under back locks.
	parts.ball(Vector3(0, 0.178, -0.035), Vector3(0.108, 0.082, 0.108), HAIR)
	var shine := HAIR.lightened(0.08)
	for side: float in [-1.0, 1.0]:
		parts.tube([Vector3(side * 0.007, 0.231, 0.024), Vector3(side * 0.040, 0.222, 0.067), Vector3(side * 0.075, 0.198, 0.072), Vector3(side * 0.095, 0.147, 0.056), Vector3(side * 0.092, 0.103, 0.050)],
			[Vector2(0.009, 0.012), Vector2(0.024, 0.017), Vector2(0.020, 0.018), Vector2(0.013, 0.013), Vector2(0.001, 0.002)], shine if side < 0 else HAIR, 0.0, 0.12)
		parts.tube([Vector3(side * 0.075, 0.182, 0.035), Vector3(side * 0.099, 0.099, 0.018), Vector3(side * 0.103, -0.025, 0.032), Vector3(side * 0.096, -0.15, 0.050), Vector3(side * 0.084, -0.265, 0.039)],
			[Vector2(0.025, 0.021), Vector2(0.018, 0.018), Vector2(0.016, 0.017), Vector2(0.011, 0.014), Vector2(0.001, 0.001)], HAIR, 0.0, 0.36, shine)
		parts.tube([Vector3(side * 0.041, 0.218, -0.073), Vector3(side * 0.075, 0.101, -0.100), Vector3(side * 0.083, -0.13, -0.145), Vector3(side * 0.103, -0.34, -0.171), Vector3(side * 0.097, -0.56, -0.231), Vector3(side * 0.122, -0.70, -0.25)],
			[Vector2(0.045, 0.025), Vector2(0.05, 0.035), Vector2(0.058, 0.035), Vector2(0.057, 0.025), Vector2(0.038, 0.014), Vector2(0.002, 0.002)], shine if side > 0 else HAIR, 0.0, 0.78, HAIR)
	parts.tube([Vector3(0, 0.236, -0.057), Vector3(0, 0.066, -0.124), Vector3(0.005, -0.17, -0.16), Vector3(-0.013, -0.4, -0.191), Vector3(-0.026, -0.65, -0.203), Vector3(-0.017, -0.74, -0.21)],
		[Vector2(0.062, 0.036), Vector2(0.071, 0.047), Vector2(0.072, 0.036), Vector2(0.065, 0.025), Vector2(0.039, 0.015), Vector2(0.003, 0.003)], HAIR, 0.0, 0.85, shine)
	# Fine, gently curved strands catch the light without using the crowd
	# rig or transparency. Their roots follow the main lock volumes.
	for side: float in [-1.0, 1.0]:
		for i in 2:
			var off: float = i*0.025
			parts.tube([Vector3(side*(0.037+off),0.177,-0.127),Vector3(side*(0.055+off),-0.015,-0.162),Vector3(side*(0.067+off),-0.22,-0.184),Vector3(side*(0.087+off),-0.44,-0.211),Vector3(side*(0.096+off),-0.62,-0.241)],
				[Vector2(0.004,0.003),Vector2(0.006,0.004),Vector2(0.005,0.003),Vector2(0.004,0.003),Vector2(0.001,0.001)], HAIR.lightened(0.10),0.0,0.8,HAIR)
	parts.ball(Vector3(0, 0.246, -0.049), Vector3(0.043, 0.031, 0.041), HAIR)
	var gold := Color("d6ae66")
	parts.rod(Vector3(-0.092, 0.237, -0.05), Vector3(0.094, 0.259, -0.047), 0.0035, gold)
	# Plum ornament and tiny hanging bead, a silhouette detail in play.
	for petal in 5:
		var a: float = TAU * petal / 5.0
		parts.ball(Vector3(0.078 + cos(a) * 0.011, 0.255 + sin(a) * 0.011, -0.03), Vector3(0.008, 0.008, 0.004), Color("eee8f4"))
	parts.ball(Vector3(0.078, 0.255, -0.024), Vector3.ONE * 0.005, gold)
	if realm > 0:
		for step in 5:
			var angle: float = (step - 2) * 0.42
			var from := Vector3(sin(angle) * 0.078, 0.229, cos(angle) * 0.071 - 0.008)
			var to := from + Vector3(sin(angle) * 0.018, 0.065 - absf(step - 2) * 0.012, 0)
			parts.rod(from, to, 0.007, gold, 0.2, 0.002)
		parts.ball(Vector3(0, 0.25, 0.08), Vector3.ONE * 0.009, Color("abe8ff"), 0.7)
