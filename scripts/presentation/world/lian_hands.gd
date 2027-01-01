extends RefCounted
## Anatomical five-digit hands in the existing Figure wrist coordinates.
## The jian handle runs on +Z at (x=0, y=-0.050), radius 0.013m; the radial
## finger arcs leave space for that handle. Relaxed hands curl toward the
## palm, with a separate opposable thumb and unequal digit lengths.
const Parts = preload("res://scripts/presentation/world/part_mesh.gd")
const SKIN := Color("f2cfba")
const NAIL := Color("d9a29a")
const SHAFT_Y := -0.05
const SHAFT_RADIUS := 0.013


static func attach(figure: Node3D) -> void:
	# At the size of a fingertip the body outline would be wider than a
	# quarter of the finger. Retain the same material and lighting but
	# reduce the outline to a fine line; no separate hand draw per digit.
	var material: ShaderMaterial = figure.surface.duplicate()
	var line: ShaderMaterial = figure.surface.next_pass.duplicate()
	line.set_shader_parameter("width", 0.00085)
	line.set_shader_parameter("sink", 0.0045)
	material.next_pass = line
	figure.hand_surface = material
	var left: MeshInstance3D = figure._put("hand_l", relaxed(-1.0))
	var right: MeshInstance3D = figure._put("hand_r", relaxed(1.0))
	var grip: MeshInstance3D = figure._put("hand_r", held())
	for mesh: MeshInstance3D in [left, right, grip]:
		mesh.material_override = material
	left.name = "LianLeftRelaxed"
	right.name = "LianRightRelaxed"
	grip.name = "LianRightJianGrip"
	figure.relaxed_hand = right
	figure.gripping_hand = grip
	right.visible = figure.weapon != "jian"
	grip.visible = figure.weapon == "jian"


static func relaxed(mirror: float, skin: Color = SKIN, quality: float = 1.0) -> Parts:
	var parts := Parts.new()
	parts.fine = quality
	# Wrist is narrower than the tapered metacarpals; the palm's depth is
	# along X and width along Z. This is mirrored for inward-facing palms.
	parts.tube([
		Vector3(0,0.010,0), Vector3(0,-0.006,0),
		Vector3(mirror*0.002,-0.027,0), Vector3(mirror*0.003,-0.050,-0.001),
		Vector3(mirror*0.004,-0.062,0.0), Vector3(mirror*0.007,-0.066,0.0)],
		[Vector2(0.019,0.021),Vector2(0.019,0.023),Vector2(0.017,0.029),
		Vector2(0.014,0.035),Vector2(0.011,0.029),Vector2(0.008,0.024)],skin)
	var lengths: Array[float] = [0.060,0.072,0.065,0.051]
	var widths: Array[float] = [0.0082,0.0085,0.0074,0.0064]
	var spacing: Array[float] = [0.024,0.007,-0.010,-0.026]
	for i in 4:
		var a: float = -0.056 if i == 3 else -0.061
		var l: float = lengths[i]
		var w: float = widths[i]
		var z: float = spacing[i]
		var spread: float = (1.5-i)*0.003
		var tip := Vector3(mirror*0.023,a-l*0.91,z+spread)
		var path: Array = [
			Vector3(mirror*0.003,a+0.008,z),
			Vector3(mirror*0.005,a-l*0.28,z+spread*0.3),
			Vector3(mirror*0.011,a-l*0.60,z+spread*0.7),
			Vector3(mirror*0.018,a-l*0.82,z+spread),
			tip,
			tip+Vector3(mirror*0.003,-0.002,0)]
		parts.tube(path,[Vector2(w*0.96,w*1.02),Vector2(w,w*0.92),Vector2(w*0.88,w*0.86),Vector2(w*0.73,w*0.72),Vector2(w*0.56,w*0.57),Vector2(0.001,0.001)],skin,0,0,null,Vector3.BACK)
		# Thin, matte nail on the dorsal tip, subtle at regular camera scale.
		parts.ball(tip+Vector3(-mirror*w*0.40,0.005,0),Vector3(0.0012,0.006,w*0.39),NAIL,0,Vector3(0,0,mirror*0.42))
	# The first metacarpal departs from the index side of the palm and its
	# joints turn independently towards the index, rather than an extra
	# straight finger beside four parallel cylinders.
	parts.tube([
		Vector3(mirror*0.002,-0.024,0.025),
		Vector3(mirror*0.010,-0.039,0.039),
		Vector3(mirror*0.023,-0.056,0.041),
		Vector3(mirror*0.029,-0.072,0.033),
		Vector3(mirror*0.030,-0.077,0.028)],
		[Vector2(0.012,0.010),Vector2(0.010,0.009),Vector2(0.009,0.008),Vector2(0.007,0.007),Vector2(0.001,0.001)], skin,0,0,null,Vector3.BACK)
	parts.ball(Vector3(mirror*0.029,-0.071,0.037),Vector3(0.003,0.005,0.0012),NAIL)
	return parts


static func held(shaft_radius: float = SHAFT_RADIUS, skin: Color = SKIN, quality: float = 1.0) -> Parts:
	var parts := Parts.new()
	parts.fine = quality
	# Palm shifts to the outside of the shaft and widens towards the
	# knuckles. The closest point at the shaft is x=-0.016, not through it.
	parts.tube([
		Vector3(0,0.010,0),Vector3(-0.005,0.0,0),
		Vector3(-0.013,-0.018,0),Vector3(-0.023-(shaft_radius-SHAFT_RADIUS),-0.031,0),
		Vector3(-0.026-(shaft_radius-SHAFT_RADIUS),-0.043,0),Vector3(-0.026-(shaft_radius-SHAFT_RADIUS),-0.050,0)],
		[Vector2(0.019,0.021),Vector2(0.017,0.023),Vector2(0.015,0.029),
		Vector2(0.012,0.034),Vector2(0.010,0.035),Vector2(0.008,0.031)],skin)
	var spacing: Array[float] = [0.028,0.009,-0.010,-0.028]
	var widths: Array[float] = [0.0084,0.0090,0.0080,0.0070]
	var finish: Array[float] = [345.0,355.0,348.0,325.0]
	for i in 4:
		var w: float = widths[i]
		var z: float = spacing[i]
		var path: Array = [Vector3(-0.024-(shaft_radius-SHAFT_RADIUS),-0.031,z)]
		var sizes: Array = [Vector2(w*0.9,0.007)]
		# Individual phalanges curve around the handle. 0.023m centre
		# radius less the largest 0.008m radial thickness still clears
		# the real 0.013m cylinder, rather than intersecting the grip.
		for k in range(5):
			var a: float = deg_to_rad(lerpf(180.0,finish[i],float(k)/4.0))
			var r: float = shaft_radius+0.010
			path.append(Vector3(cos(a)*r,SHAFT_Y+sin(a)*r,z))
			sizes.append(Vector2(w*(1.0-0.10*k),0.0075-0.0008*k))
		var tip: Vector3 = path.back()
		path.append(tip+Vector3(-0.002,0.002,0))
		sizes.append(Vector2(0.001,0.001))
		parts.tube(path,sizes,SKIN,0,0,null,Vector3.BACK)
		parts.ball(tip+Vector3(0.0035,-0.0025,0),Vector3(0.0012,0.004,w*0.32),NAIL)
	# Thumb comes around the index end and opposes the fingers over the
	# top of the handle, with a visible gap before the guard.
	parts.tube([
		Vector3(-0.009,-0.013,0.022),
		Vector3(-0.009,-0.022+(shaft_radius-SHAFT_RADIUS),0.038),
		Vector3(0.008,-0.026+(shaft_radius-SHAFT_RADIUS),0.042),
		Vector3(0.023+(shaft_radius-SHAFT_RADIUS),-0.033,0.032),
		Vector3(0.025+(shaft_radius-SHAFT_RADIUS),-0.041,0.017),
		Vector3(0.024+(shaft_radius-SHAFT_RADIUS),-0.042,0.013)],
		[Vector2(0.012,0.009),Vector2(0.011,0.009),Vector2(0.009,0.008),
		Vector2(0.008,0.007),Vector2(0.006,0.005),Vector2(0.001,0.001)],skin,0,0,null,Vector3.UP)
	parts.ball(Vector3(0.029+(shaft_radius-SHAFT_RADIUS),-0.037,0.023),Vector3(0.0012,0.004,0.005),NAIL)
	return parts
