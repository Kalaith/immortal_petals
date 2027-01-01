extends RefCounted
## Secondary motion only while dancing. Sample the skinned figure after
## posing so the wrists, head and waist can all be travelling different ways.
var _previous: Dictionary = {}
var _angles: Dictionary = {}
var _values: Dictionary = {}
var _speeds: Dictionary = {}
var _dt := 0.0
var _clock := 0.0
var _original: Mesh
var _paint: Material
var _ribbon := ImmediateMesh.new()


## Damped springs, integrated in small steps even on a slow frame. Feed
## the lighter tips from the motion of their parent, not the original goal.
func _spring(key: String, goal: Vector3, frequency: float, damping: float = .65) -> Vector3:
	var p: Vector3 = _values.get(key, Vector3.ZERO)
	var v: Vector3 = _speeds.get(key, Vector3.ZERO)
	var steps := maxi(1, ceili(_dt * 120))
	var h := _dt / steps
	for i in steps:
		v += ((goal - p) * frequency - 2 * damping * v) * frequency * h
		p += v * h
	_values[key] = p
	_speeds[key] = v
	return p


func _velocity(key: String, point: Vector3) -> Vector3:
	var last: Vector3 = _previous.get(key, point)
	_previous[key] = point
	return ((point - last) / maxf(_dt, .001)).limit_length(6)


func _spin(key: String, basis: Basis) -> float:
	var angle := atan2(basis.z.x, basis.z.z)
	var speed := angle_difference(_angles.get(key, angle), angle) / maxf(_dt, .001)
	_angles[key] = angle
	return clampf(speed, -8, 8)


func advance(actor: Node3D, body: Node3D, dt: float) -> void:
	_dt = minf(.1, dt)
	var skel: Skeleton3D = actor.skeleton
	var ids: Dictionary = actor._bones
	var offset := 1.63 if actor.identity == "su" else (3.79 if actor.identity == "hong" else 0.0)
	_clock += _dt
	var breath := _clock * (1.86 + .15 * sin(offset)) + offset
	actor.turn_bone("Chest", Vector3(.025 * sin(breath), .012 * cos(breath), 0))
	var head := skel.global_transform * skel.get_bone_global_pose(ids.Head)
	var hips := skel.global_transform * skel.get_bone_global_pose(ids.Hips)
	var speed := _spin("waist", hips.basis)
	var stride := hips.basis.inverse() * _velocity("waist", hips.origin)
	var drift := Vector3(stride.z, 0, -stride.x)
	var loose := _spring("sash", Vector3(.072 * absf(speed), -.095 * speed, .055 * speed) + drift * .23, 12)
	var tip := _spring("sash_tip", loose * .92, 9, .5)
	actor.turn_bone("Sash", loose)
	actor.turn_bone("SashTip", tip + Vector3(.058 * sin(breath * 2.2), 0, 0))
	_hair(actor, head, breath)
	for side: String in ["Left", "Right"]:
		_sleeve(actor, side)
	_skirt(actor, drift, speed, stride.y)
	if body.shawl != null:
		var chest := skel.global_transform * skel.get_bone_global_pose(ids.Chest)
		_shawl(body, chest, breath)


func _hair(actor: Node3D, head: Transform3D, breath: float) -> void:
	var turn := _spin("head", head.basis)
	var speed := head.basis.inverse() * _velocity("head", head.origin)
	var pull := Vector3(.064 * absf(turn) + .16 * speed.z, -.066 * turn, .08 * turn - .19 * speed.x)
	pull.x = maxf(-.08, pull.x)
	var tie := _spring("tie", pull, 14)
	actor.turn_bone("HairTie", tie * 1.22)
	for side: String in ["Left", "Right"]:
		actor.turn_bone(side + "Drop", tie * .73)
		actor.turn_bone(side + "Pin", tie * .57)
	for j in 13:
		var lock := "Lock" + str(j)
		var tip := "Tip" + str(j)
		var ripple := .037 * sin(breath * 1.84 + j * .48)
		var outer := (j - 6) / 6.0
		var root := _spring(lock, pull * .86 + Vector3(ripple, 0, outer * .074), 13.5 + outer * 2.7)
		var end := _spring(tip, root * .74 + Vector3(0, ripple, ripple * 1.5), 9 + outer * 1.8, .53)
		actor.turn_bone(lock, root)
		actor.turn_bone(tip, end)


## The cuff hangs below the forearm. Resolve gravity and air resistance
## in that forearm's bind frame so even a lifted sleeve falls correctly.
func _sleeve(actor: Node3D, side: String) -> void:
	var skel: Skeleton3D = actor.skeleton
	var elbow := skel.find_bone(side + "LowerArm")
	var hand := skel.find_bone(side + "Hand")
	var wrist := skel.global_transform * skel.get_bone_global_pose(hand)
	var arm := skel.global_transform * skel.get_bone_global_pose(elbow)
	var drag := _velocity(side, wrist.origin)
	var along := arm.origin.direction_to(wrist.origin)
	var basis := arm.basis * skel.get_bone_global_rest(elbow).basis.inverse()
	var force := Vector3.DOWN * .145 - drag * .123
	var torque := basis.inverse() * along.cross(force)
	var roll := along.dot(drag.cross(Vector3.UP)) * .17
	var twist := basis.inverse() * along * clampf(roll, -.41, .41)
	var swing := _spring(side, torque.limit_length(.285) + twist, 17, .6)
	actor.turn_bone(side + "Sleeve", swing)
	actor.turn_bone(side + "Twist", twist * .21)


func _skirt(actor: Node3D, drift: Vector3, speed: float, climb: float) -> void:
	var skel: Skeleton3D = actor.skeleton
	var left := skel.get_bone_global_pose(actor._bones.LeftLowerLeg).origin
	var right := skel.get_bone_global_pose(actor._bones.RightLowerLeg).origin
	var pull := _spring("pleats", drift * .105 + Vector3(0, -speed * .044, 0), 15)
	var hem := _spring("edge", pull * .66, 10, .56)
	for i in 8:
		var a := i * PI/4
		var knee := maxf(left.z, right.z) if i == 0 else (left.z if i < 4 else right.z)
		var clear := clampf((knee - .102) * 2.5, 0, .63) * maxf(0, cos(a))
		var outward := Vector3(-cos(a), 0, sin(a))
		var flare := .043 * absf(speed) + .102 * maxf(-climb, 0)
		var lifted := _spring("panel" + str(i), outward * flare, 12 + 1.5 * sin(a), .55)
		var panel := pull + lifted
		panel.x = lerpf(panel.x, minf(panel.x, -clear), smoothstep(0, .055, clear))
		actor.turn_bone("Skirt" + str(i), panel)
		actor.turn_bone("Hem" + str(i), hem + lifted * .54 + Vector3(-clear * .24, 0, 0))


## Pin the shawl's arch to the ribcage. The two tails pick up the turn in
## stages, unfurl outwards and trail past the waist as she slows down.
func _shawl(body: Node3D, chest: Transform3D, breath: float) -> void:
	var shawl: MeshInstance3D = body.shawl
	if _original == null:
		_original = shawl.mesh
		_paint = shawl.material_override
		var paint := _paint.duplicate() as ShaderMaterial
		paint.set_shader_parameter("soft_shading", 1.0)
		paint.set_shader_parameter("material_exposure", .79)
		paint.set_shader_parameter("rim_power", .16)
		shawl.material_override = paint
		shawl.mesh = _ribbon
	shawl.global_transform = chest.translated_local(Vector3(0, -.20, 0))
	var rate := _spin("chest", chest.basis)
	var pull := chest.basis.inverse() * _velocity("chest", chest.origin)
	var flow := _spring("arch", Vector3(absf(rate), -rate, -pull.y), 16)
	var drag := _spring("drag", -pull, 12)
	var silk := Color(body.look.trim).lerp(Color(body.look.glow), .5)
	_ribbon.clear_surfaces()
	for side: float in [-1.0, 1.0]:
		var key := "ribbon" + str(side)
		var mid := _spring(key, flow, 12 + side, .67)
		var end := _spring(key + "tip", mid, 9 - side, .51)
		var points := PackedVector3Array()
		for i in 33:
			var t := i / 32.0
			var arch := Vector3(0, .54, -.22).bezier_interpolate(
				Vector3(side * .52, .56, -.25), Vector3(side * .31, -.16, -.19),
				Vector3(side * .54, -.67, -.40), t)
			var lag := flow.lerp(mid, t).lerp(end, t*t)
			var wave := sin(2.4 * breath + side * 1.7 - t * 8.0) * t
			var spread := lag.x * t * t
			arch.x += side * (.067 * spread + .084 * wave)
			arch.y += .128 * spread + .11 * lag.z * t*t + .062 * wave
			arch.z += .095 * wave - .055 * spread
			arch = arch.rotated(Vector3.UP, lag.y * .225 * t*t)
			points.append(arch + drag * .21 * t*t)
		_strip(points, side, silk, breath, end.y)


func _strip(points: PackedVector3Array, side: float, silk: Color, breath: float, spin: float) -> void:
	for face: float in [1.0, -1.0]:
		_ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		var width_axis := Vector3.DOWN * side
		for i in points.size():
			var t := i / float(points.size() - 1)
			var along := points[maxi(i - 1, 0)].direction_to(points[mini(i + 1, points.size() - 1)])
			# Transport the edge around the curve so it cannot flip when a
			# section of silk points directly towards the viewer.
			width_axis = width_axis.slide(along).normalized()
			var twist := t * (.95 * sin(breath * 1.5 - 7 * t + side) + .2 * spin)
			var across := width_axis.rotated(along, twist)
			var width := .014 + .023 * sin(PI * t) + .005 * t
			_ribbon.surface_set_normal(across.cross(along) * face)
			for edge: float in [-face, face]:
				var dye := silk.lerp(Color.WHITE, .17 + side * edge * .13)
				dye.a = .25
				_ribbon.surface_set_color(dye)
				_ribbon.surface_add_vertex(points[i] + across * width * edge)
		_ribbon.surface_end()


func restore(shawl: MeshInstance3D) -> void:
	if shawl != null and _original != null:
		shawl.mesh = _original
		shawl.material_override = _paint
		shawl.transform = Transform3D.IDENTITY
